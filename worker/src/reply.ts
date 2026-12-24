/** Enough to show a grid. The app checks the content and asks about it. */
export type Reply = { kind: "other" } | ({ kind: "timetable" } & Record<string, unknown>);

const fields = ["class_name", "periods", "days", "subjects", "choices", "unsure"] as const;

/** Null if the text is broken. Leaves out fields that nobody asked for. */
export function readReply(text: unknown): Reply | null {
  if (typeof text !== "string" || text.length > 40_000) return null;
  let value: unknown;
  try {
    value = JSON.parse(text);
  } catch {
    return null;
  }
  if (!isObject(value)) return null;
  if (value.kind === "other") return { kind: "other" };
  if (value.kind !== "timetable") return null;
  const { periods, days } = value;
  if (!Array.isArray(periods) || periods.length === 0) return null;
  if (!Array.isArray(days) || !days.some(hasCell)) return null;
  for (const name of ["subjects", "choices", "unsure"]) {
    if (value[name] != null && !Array.isArray(value[name])) return null;
  }
  const reply: Reply = { kind: "timetable" };
  for (const name of fields) reply[name] = value[name] ?? (name === "class_name" ? "" : []);
  return reply;
}

function hasCell(day: unknown): boolean {
  return (
    isObject(day) &&
    Array.isArray(day.cells) &&
    day.cells.some((cell) => Array.isArray(cell) && cell.length === 3)
  );
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
