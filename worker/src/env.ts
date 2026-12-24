export interface Env {
  STORE: Pick<KVNamespace, "get" | "put">;
  FIREBASE_PROJECT: string;
  GROQ_MODEL: string;
  GROQ_REASONING: string;
  DAILY_LIMIT: string;
  PERSON_LIMIT: string;
  /** Set with `npx wrangler secret put GROQ_API_KEY`. Never in a file here. */
  GROQ_API_KEY: string;
}

export type ErrorCode =
  | "sign_in"
  | "too_big"
  | "daily_limit"
  | "busy"
  | "unreadable"
  | "not_a_timetable"
  | "down";

const statuses: Record<ErrorCode, number> = {
  sign_in: 401,
  too_big: 413,
  daily_limit: 429,
  busy: 429,
  unreadable: 422,
  not_a_timetable: 422,
  down: 503,
};

/** Something the app has a text for. */
export class Refusal extends Error {
  readonly code: ErrorCode;
  readonly seconds: number | undefined;

  constructor(code: ErrorCode, seconds?: number) {
    super(code);
    this.code = code;
    this.seconds = seconds;
  }

  get status(): number {
    return statuses[this.code];
  }
}
