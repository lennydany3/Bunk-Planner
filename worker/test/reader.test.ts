import assert from "node:assert/strict";
import { beforeEach, mock, test } from "node:test";

import type { Env } from "../src/env.ts";
import worker from "../src/index.ts";
import { forgetKeys } from "../src/token.ts";

const project = "bunk-planner-3";
const rsa = {
  name: "RSASSA-PKCS1-v1_5",
  hash: "SHA-256",
  modulusLength: 2048,
  publicExponent: new Uint8Array([1, 0, 1]),
};
const newPair = async () =>
  (await crypto.subtle.generateKey(rsa, true, ["sign", "verify"])) as CryptoKeyPair;
const pair = await newPair();
const stranger = await newPair();
const publicKey = (await crypto.subtle.exportKey("jwk", pair.publicKey)) as JsonWebKey;

const code = (data: string | ArrayBuffer) =>
  Buffer.from(data as string).toString("base64url");

async function token(claims: object = {}, head: object = {}, key = pair.privateKey) {
  const now = Math.floor(Date.now() / 1000);
  const text = [
    code(JSON.stringify({ alg: "RS256", kid: "one", ...head })),
    code(
      JSON.stringify({
        aud: project,
        iss: `https://securetoken.google.com/${project}`,
        iat: now - 10,
        exp: now + 3600,
        sub: "ann",
        ...claims,
      }),
    ),
  ].join(".");
  const signature = await crypto.subtle.sign(rsa.name, key, new TextEncoder().encode(text));
  return `${text}.${code(signature)}`;
}

const jpeg = (n = 0) => Buffer.from([0xff, 0xd8, 0xff, n]).toString("base64");
const rest = {
  kind: "timetable",
  class_name: "III CSE",
  days: [{ day: "Mon", cells: [[1, 1, "CN"]] }],
  subjects: [],
  choices: [],
  unsure: [],
};
/** What Groq says, and what the app gets. */
const said = { ...rest, columns: [[1, "8:00-8:50"]] };
const good = { ...rest, periods: [["8:00", "8:50"]] };

let store: Map<string, string>;
let env: Env;
/** What Groq says next. The last one stays. */
let groq: (() => Response)[];
let asked: { headers: Headers; body: any }[];
let keyLoads: number;
let logs: string[];

const says = (content: unknown) => () =>
  Response.json({
    choices: [{ message: { content: typeof content === "string" ? content : JSON.stringify(content) } }],
  });

beforeEach(() => {
  forgetKeys();
  store = new Map();
  env = {
    STORE: {
      get: async (key: string, type?: unknown) => {
        const text = store.get(key) ?? null;
        return type === "json" && text ? JSON.parse(text) : text;
      },
      put: async (key: string, value: string) => void store.set(key, value),
    } as unknown as Env["STORE"],
    FIREBASE_PROJECT: project,
    GROQ_MODEL: "some/model",
    GROQ_REASONING: "none",
    DAILY_LIMIT: "35",
    PERSON_LIMIT: "5",
    GROQ_API_KEY: "secret-key",
  };
  groq = [says(said)];
  asked = [];
  keyLoads = 0;
  logs = [];
  mock.restoreAll();
  mock.method(console, "log", (...parts: unknown[]) => void logs.push(parts.join(" ")));
  mock.method(globalThis, "fetch", async (url: string, init: RequestInit) => {
    if (url.startsWith("https://www.googleapis.com/")) {
      keyLoads++;
      return Response.json(
        { keys: [{ ...publicKey, kid: "one" }] },
        { headers: { "cache-control": "public, max-age=20000" } },
      );
    }
    assert.equal(url, "https://api.groq.com/openai/v1/chat/completions");
    asked.push({ headers: new Headers(init.headers), body: JSON.parse(init.body as string) });
    return (groq.length > 1 ? groq.shift()! : groq[0]!)();
  });
});

async function send(image: unknown = jpeg(), { as, body }: { as?: string; body?: string } = {}) {
  const answer = await worker.fetch(
    new Request("https://reader/v1/timetable", {
      method: "POST",
      headers: { Authorization: `Bearer ${as ?? (await token())}` },
      body: body ?? JSON.stringify({ image }),
    }),
    env,
  );
  return { status: answer.status, body: (await answer.json()) as any };
}
const refused = (status: number, error: string, seconds?: number) => ({
  status,
  body: seconds === undefined ? { error } : { error, seconds },
});

test("a photo comes back as a timetable", async () => {
  assert.deepEqual(await send(), { status: 200, body: good });
  const [{ headers, body }] = asked as [(typeof asked)[0]];
  assert.equal(headers.get("Authorization"), "Bearer secret-key");
  assert.equal(body.model, "some/model");
  assert.equal(body.temperature, 0);
  assert.equal(body.reasoning_effort, "none");
  assert.equal(body.max_completion_tokens, 3000);
  assert.deepEqual(body.response_format, { type: "json_object" });
  assert.equal(body.messages[0].content[1].image_url.url, `data:image/jpeg;base64,${jpeg()}`);
  // The saved result never holds the photo.
  assert.ok(![...store.values()].some((v) => v.includes(jpeg())));
});

test("only with a valid token of our own project", async () => {
  const now = Math.floor(Date.now() / 1000);
  for (const bad of [
    "",
    "a.b.c",
    await token({ aud: "other" }),
    await token({ iss: "https://securetoken.google.com/other" }),
    await token({ exp: now - 100 }),
    await token({ iat: now + 1000 }),
    await token({ sub: "" }),
    await token({}, { alg: "none" }),
    await token({}, { alg: "HS256" }),
    await token({}, { kid: "two" }),
    await token({}, {}, stranger.privateKey),
    (await token()).slice(0, -6) + "AAAAAA",
  ]) {
    assert.deepEqual(await send(jpeg(), { as: bad }), refused(401, "sign_in"));
  }
  assert.equal(asked.length, 0);
  assert.equal(store.size, 0);
});

test("Google's keys are cached", async () => {
  await send(jpeg(1));
  await send(jpeg(2));
  await send(jpeg(3), { as: await token({}, { kid: "made-up" }) });
  assert.equal(keyLoads, 1);
});

test("too big, and not a JPEG", async () => {
  assert.deepEqual(await send("A".repeat(1_500_004)), refused(413, "too_big"));
  assert.deepEqual(await send("A".repeat(3_000_000)), refused(413, "too_big"));
  const png = Buffer.from([0x89, 0x50, 0x4e, 0x47]).toString("base64");
  for (const image of [png, "", "%%%", 7, null]) {
    assert.deepEqual(await send(image), refused(422, "unreadable"));
  }
  assert.deepEqual(await send(0, { body: "no json" }), refused(422, "unreadable"));
  assert.equal(asked.length, 0);
});

test("the same photo is read once", async () => {
  await send();
  assert.deepEqual(await send(jpeg(), { as: await token({ sub: "bob" }) }), {
    status: 200,
    body: good,
  });
  assert.equal(asked.length, 1);
  env.GROQ_MODEL = "better/model"; // A new model may do better.
  await send();
  assert.equal(asked.length, 2);
});

test("5 a day for one person, and a total for all", async () => {
  for (let i = 0; i < 5; i++) assert.equal((await send(jpeg(i))).status, 200);
  assert.deepEqual(await send(jpeg(9)), refused(429, "daily_limit"));
  assert.equal((await send(jpeg(0))).status, 200); // Already read.
  env.DAILY_LIMIT = "6";
  const as = await token({ sub: "bob" });
  assert.equal((await send(jpeg(10), { as })).status, 200);
  assert.deepEqual(await send(jpeg(11), { as }), refused(429, "daily_limit"));
  assert.equal(asked.length, 6);
  env.DAILY_LIMIT = "typo";
  assert.deepEqual(await send(jpeg(12), { as }), refused(429, "daily_limit"));
});

test("Groq is busy: says how long, and does not count it", async () => {
  groq = [() => Response.json({}, { status: 429, headers: { "retry-after": "37.2" } })];
  for (let i = 0; i < 7; i++) assert.deepEqual(await send(), refused(429, "busy", 38));
  groq = [() => Response.json({}, { status: 429, headers: { "retry-after": "4000" } })];
  assert.deepEqual(await send(), refused(429, "daily_limit"));
  groq = [says(said)];
  assert.equal((await send()).status, 200);
});

test("a broken reply gets one more try", async () => {
  groq = [says("{ broken"), says(said)];
  assert.equal((await send()).status, 200);
  assert.equal(asked.length, 2);

  groq = [() => Response.json({ error: { code: "json_validate_failed" } }, { status: 400 })];
  assert.deepEqual(await send(jpeg(1)), refused(422, "unreadable"));
  assert.equal(asked.length, 4);

  groq = [says({ kind: "timetable", columns: [], days: [] })];
  assert.deepEqual(await send(jpeg(2)), refused(422, "unreadable"));
  assert.equal(asked.length, 5); // The fifth read of the day, so no second try.
});

test("not a timetable is remembered as well", async () => {
  groq = [says({ kind: "other", note: "x" })];
  assert.deepEqual(await send(), refused(422, "not_a_timetable"));
  assert.deepEqual(await send(), refused(422, "not_a_timetable"));
  assert.equal(asked.length, 1);
});

test("Groq is down", async () => {
  for (const status of [401, 404, 500]) {
    groq = [() => Response.json({ error: { code: "x y secret" } }, { status })];
    assert.deepEqual(await send(), refused(503, "down"));
  }
  groq = [
    () => {
      throw new DOMException("late", "TimeoutError");
    },
  ];
  assert.deepEqual(await send(), refused(503, "down"));
});

test("nothing private in the logs", async () => {
  groq = [() => Response.json({ error: { code: "bad", message: "hello" } }, { status: 500 })];
  const as = await token();
  await send(jpeg(), { as });
  const text = logs.join("\n");
  assert.equal(text, "groq: 500 bad");
  for (const secret of [as, "secret-key", jpeg(), "ann", "hello"]) {
    assert.ok(!text.includes(secret));
  }
});

test("only one route", async () => {
  const get = (path: string) => worker.fetch(new Request(`https://reader${path}`), env);
  assert.equal((await get("/")).status, 404);
  assert.equal((await get("/v1/timetable")).status, 405);
});

test("breaks and lunch leave a gap, and are never a class", async () => {
  const columns = (numbers: unknown[]) =>
    [
      "8.00-8:50", "8:50-9:40", "9:40 -10:30", "10:30-10:50", "10:50\u201311:40",
      "11:40 to 12:30", "12:30-1:15", "1:15-2:00", "2:00-2:45",
    ].map((time, i) => [numbers[i], time]);
  const periods = [
    ["8.00", "8:50"], ["8:50", "9:40"], ["9:40", "10:30"], ["10:50", "11:40"],
    ["11:40", "12:30"], ["1:15", "2:00"], ["2:00", "2:45"],
  ];
  const cases: [unknown[], number, number][] = [
    [[1, 2, 3, null, 4, 5, null, 6, 7], 4, 6],
    [[1, 2, 3, "BREAK", 4, 5, "Lunch", 6, 7], 4, 6],
    [[1, 2, 3, null, 5, 6, null, 8, 9], 5, 8], // Counted the breaks as well.
  ];
  for (const [i, [numbers, lab, last]] of cases.entries()) {
    const cells = [[lab, 2, "CN LAB"], [last, 2, "ML LAB"], [12, 1, "X"]];
    groq = [
      says({ ...rest, columns: columns(numbers), days: [{ day: null, cells }], unsure: [[1, last, "cut"]] }),
    ];
    const { body } = await send(jpeg(i));
    assert.deepEqual(body.periods, periods);
    assert.deepEqual(body.days[0].cells, [[4, 2, "CN LAB"], [6, 2, "ML LAB"], [12, 1, "X"]]);
    assert.deepEqual(body.unsure, [[1, 6, "cut"]]);
    assert.equal(body.columns, undefined);
  }
});
