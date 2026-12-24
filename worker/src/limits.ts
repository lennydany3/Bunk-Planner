import { type Env, Refusal } from "./env.ts";

const twoDays = 2 * 24 * 60 * 60;

/** Counters in KV. Two reads at the same moment may count as one. */
export class Limits {
  readonly #env: Env;
  readonly #counters: { key: string; limit: number }[];

  constructor(env: Env, person: string, day = new Date().toISOString().slice(0, 10)) {
    this.#env = env;
    this.#counters = [
      { key: `count:${day}:${person}`, limit: Number(env.PERSON_LIMIT) },
      { key: `count:${day}`, limit: Number(env.DAILY_LIMIT) },
    ];
  }

  /** Counts one read, or refuses it. */
  async take(): Promise<void> {
    const counts = await this.#read();
    // Written this way so that a limit that is not a number refuses.
    if (!this.#counters.every(({ limit }, i) => counts[i]! < limit)) {
      throw new Refusal("daily_limit");
    }
    await this.#change(counts, 1);
  }

  /** For a read that Groq did not do. */
  async giveBack(): Promise<void> {
    await this.#change(await this.#read(), -1);
  }

  async #read(): Promise<number[]> {
    return Promise.all(
      this.#counters.map(async ({ key }) => Number((await this.#env.STORE.get(key)) ?? 0)),
    );
  }

  async #change(counts: number[], by: number): Promise<void> {
    // KV takes one write a second for each key. Missing one is fine here.
    await Promise.allSettled(
      this.#counters.map(({ key }, i) =>
        this.#env.STORE.put(key, String(Math.max(0, counts[i]! + by)), {
          expirationTtl: twoDays,
        }),
      ),
    );
  }
}
