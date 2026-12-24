import { Refusal } from "./env.ts";

const keysUrl =
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

/** Clocks are never exactly the same. */
const slack = 60;

type Key = JsonWebKey & { kid: string };
let cached: { keys: Key[]; until: number; loaded: number } | undefined;

/** For tests. */
export function forgetKeys(): void {
  cached = undefined;
}

async function loadKeys(now: number): Promise<Key[]> {
  try {
    const answer = await fetch(keysUrl, { signal: AbortSignal.timeout(10_000) });
    if (!answer.ok) throw new Error();
    const { keys } = (await answer.json()) as { keys: Key[] };
    const age = /max-age=(\d+)/.exec(answer.headers.get("cache-control") ?? "");
    cached = { keys, loaded: now, until: now + Number(age?.[1] ?? 0) };
    return keys;
  } catch {
    throw new Refusal("down");
  }
}

async function keyFor(kid: unknown, now: number): Promise<Key | undefined> {
  const find = (keys: Key[]) => keys.find((key) => key.kid === kid);
  if (cached && now < cached.until) {
    const key = find(cached.keys);
    // Google may have new ones, but made up ids must not cause many requests.
    if (key || now - cached.loaded < 60) return key;
  }
  return find(await loadKeys(now));
}

function bytes(base64url: string): Uint8Array<ArrayBuffer> {
  const text = atob(base64url.replaceAll("-", "+").replaceAll("_", "/"));
  return Uint8Array.from(text, (c) => c.charCodeAt(0));
}

function part(base64url: string): Record<string, unknown> {
  const value: unknown = JSON.parse(new TextDecoder().decode(bytes(base64url)));
  if (typeof value !== "object" || value === null) throw new Error();
  return value as Record<string, unknown>;
}

/** Checks a Firebase ID token and returns whose it is. */
export async function personOf(
  authorization: string | null,
  project: string,
  now = Date.now() / 1000,
): Promise<string> {
  const token = /^Bearer ([\w-]+)\.([\w-]+)\.([\w-]+)$/.exec(authorization ?? "");
  if (!token) throw new Refusal("sign_in");
  const [, head, body, signature] = token as unknown as [string, string, string, string];
  try {
    const { alg, kid } = part(head);
    if (alg !== "RS256") throw new Error();
    const jwk = await keyFor(kid, now);
    if (!jwk) throw new Error();
    const rsa = { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" };
    const key = await crypto.subtle.importKey("jwk", jwk, rsa, false, ["verify"]);
    const signed = new TextEncoder().encode(`${head}.${body}`);
    if (!(await crypto.subtle.verify(rsa.name, key, bytes(signature), signed))) {
      throw new Error();
    }
    const { aud, iss, exp, iat, sub } = part(body);
    const isRight =
      aud === project &&
      iss === `https://securetoken.google.com/${project}` &&
      typeof exp === "number" &&
      exp > now - slack &&
      typeof iat === "number" &&
      iat < now + slack &&
      typeof sub === "string" &&
      sub !== "" &&
      sub.length <= 128;
    if (!isRight) throw new Error();
    return sub as string;
  } catch (error) {
    throw error instanceof Refusal ? error : new Refusal("sign_in");
  }
}
