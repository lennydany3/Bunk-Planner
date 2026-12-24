import { type Env, Refusal } from "./env.ts";
import { askGroq } from "./groq.ts";
import { Limits } from "./limits.ts";
import { promptVersion } from "./prompt.ts";
import type { Reply } from "./reply.ts";
import { personOf } from "./token.ts";

const mostBase64 = 1_500_000;
const groqTime = 40_000;
const month = 30 * 24 * 60 * 60;

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (new URL(request.url).pathname !== "/v1/timetable") {
      return new Response(null, { status: 404 });
    }
    if (request.method !== "POST") return new Response(null, { status: 405 });
    try {
      return Response.json(await read(request, env));
    } catch (error) {
      const refusal = error instanceof Refusal ? error : new Refusal("down");
      if (refusal !== error) console.log("reader:", error instanceof Error ? error.name : "");
      return Response.json(
        { error: refusal.code, seconds: refusal.seconds },
        { status: refusal.status },
      );
    }
  },
};

async function read(request: Request, env: Env): Promise<Reply> {
  const person = await personOf(request.headers.get("Authorization"), env.FIREBASE_PROJECT);
  const image = await imageOf(request);
  const key = `result:${promptVersion}:${env.GROQ_MODEL}:${await fingerprint(image.bytes)}`;
  const saved = await env.STORE.get<Reply>(key, "json");
  const reply = saved ?? (await ask(env, new Limits(env, person), image.base64));
  if (!saved) {
    // Only the result, never the photo. Without it the read still worked.
    await env.STORE.put(key, JSON.stringify(reply), { expirationTtl: month }).catch(() => {});
  }
  if (reply.kind === "other") throw new Refusal("not_a_timetable");
  return reply;
}

async function ask(env: Env, limits: Limits, image: string): Promise<Reply> {
  const signal = AbortSignal.timeout(groqTime);
  await limits.take();
  let reply: Reply | null;
  try {
    reply = await askGroq(env, image, signal);
  } catch (error) {
    await limits.giveBack();
    throw error;
  }
  if (reply) return reply;
  try {
    await limits.take();
    reply = await askGroq(env, image, signal);
  } catch {
    // No second try today. The first one was the answer.
  }
  if (!reply) throw new Refusal("unreadable");
  return reply;
}

async function imageOf(request: Request): Promise<{ base64: string; bytes: Uint8Array<ArrayBuffer> }> {
  const text = await textOf(request, mostBase64 + 100);
  let base64: unknown;
  let bytes: Uint8Array<ArrayBuffer>;
  try {
    base64 = (JSON.parse(text) as { image?: unknown }).image;
    if (typeof base64 !== "string") throw new Error();
    if (base64.length > mostBase64) throw new Refusal("too_big");
    bytes = Uint8Array.from(atob(base64), (c) => c.charCodeAt(0));
  } catch (error) {
    throw error instanceof Refusal ? error : new Refusal("unreadable");
  }
  const isJpeg = bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
  if (!isJpeg) throw new Refusal("unreadable");
  return { base64: base64 as string, bytes };
}

/** Stops reading as soon as it is too much. */
async function textOf(request: Request, most: number): Promise<string> {
  const decoder = new TextDecoder();
  let text = "";
  let size = 0;
  for await (const chunk of request.body ?? []) {
    size += chunk.byteLength;
    if (size > most) throw new Refusal("too_big");
    text += decoder.decode(chunk, { stream: true });
  }
  return text + decoder.decode();
}

async function fingerprint(bytes: Uint8Array<ArrayBuffer>): Promise<string> {
  const hash = new Uint8Array(await crypto.subtle.digest("SHA-256", bytes));
  return Array.from(hash, (b) => b.toString(16).padStart(2, "0")).join("");
}
