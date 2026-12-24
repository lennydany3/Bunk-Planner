import { type Env, Refusal } from "./env.ts";
import { prompt } from "./prompt.ts";
import { type Reply, readReply } from "./reply.ts";

const url = "https://api.groq.com/openai/v1/chat/completions";

/** A longer wait means that the allowance of the day is used up. */
const longestWait = 180;

/** Asks once. Null for a broken reply. */
export async function askGroq(env: Env, image: string, signal: AbortSignal): Promise<Reply | null> {
  let answer: Response;
  let body: unknown;
  try {
    answer = await fetch(url, {
      method: "POST",
      signal,
      headers: {
        Authorization: `Bearer ${env.GROQ_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: env.GROQ_MODEL,
        temperature: 0,
        max_completion_tokens: 3000,
        response_format: { type: "json_object" },
        ...(env.GROQ_REASONING ? { reasoning_effort: env.GROQ_REASONING } : {}),
        messages: [
          {
            role: "user",
            content: [
              { type: "text", text: prompt },
              { type: "image_url", image_url: { url: `data:image/jpeg;base64,${image}` } },
            ],
          },
        ],
      }),
    });
    body = await answer.json().catch(() => null);
  } catch {
    console.log("groq: no answer");
    throw new Refusal("down");
  }
  if (answer.ok) {
    const { choices } = (body ?? {}) as { choices?: { message?: { content?: unknown } }[] };
    return readReply(choices?.[0]?.message?.content);
  }
  // Only the status and Groq's own short code, such as model_decommissioned.
  const code = String((body as { error?: { code?: unknown } } | null)?.error?.code ?? "");
  console.log("groq:", answer.status, /^\w{1,60}$/.test(code) ? code : "");
  if (answer.status === 429) {
    const seconds = Math.ceil(Number(answer.headers.get("retry-after") ?? 60)) || 60;
    throw seconds > longestWait ? new Refusal("daily_limit") : new Refusal("busy", seconds);
  }
  if (answer.status === 400 && code === "json_validate_failed") return null;
  throw new Refusal("down");
}
