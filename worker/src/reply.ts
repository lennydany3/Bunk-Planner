/** Enough to show a grid. The app checks the content and asks about it. */
export type Reply = { kind: "other" } | ({ kind: "timetable" } & Record<string, unknown>);

const fields = ["class_name", "subjects", "choices"] as const;

const pause = /break|lunch|recess|interval/i;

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
  const { days } = value;
  const classes = classColumns(value.columns);
  if (classes.length === 0) return null;
  if (!Array.isArray(days) || !days.some(hasCell)) return null;
  for (const name of ["subjects", "choices", "unsure"]) {
    if (value[name] != null && !Array.isArray(value[name])) return null;
  }
  const reply: Reply = { kind: "timetable" };
  for (const name of fields) reply[name] = value[name] ?? (name === "class_name" ? "" : []);
  const numbers = classes.map((c) => c.number);
  reply.periods = classes.map((c) => c.time);
  reply.days = days.map((day) =>
    isObject(day) && Array.isArray(day.cells)
      ? { ...day, cells: day.cells.map((cell) => renumber(cell, 0, numbers)) }
      : day,
  );
  reply.unsure = ((value.unsure ?? []) as unknown[]).map((item) => renumber(item, 1, numbers));
  return reply;
}

/** The columns with classes. Breaks and lunch only leave a gap in the times. */
function classColumns(columns: unknown): { number: number; time: [string, string] }[] {
  if (!Array.isArray(columns)) return [];
  const classes: { number: number; time: [string, string] }[] = [];
  for (const column of columns) {
    if (!Array.isArray(column) || column[0] == null || pause.test(column.join(" "))) continue;
    // "8.00-8:50", also when it came as two texts.
    const [start = "", end = ""] = column.slice(1).join("-").split(/\s*(?:[-\u2013\u2014]|\bto\b)\s*/i);
    classes.push({ number: Number(column[0]), time: [start.trim(), end.trim()] });
  }
  return classes;
}

/**
 * The app counts classes from 1. The numbers in the photo may skip a break. A
 * number without a column stays outside the grid, so that the app asks about it.
 */
function renumber(item: unknown, at: number, numbers: number[]): unknown {
  if (!Array.isArray(item) || item[at] == null) return item;
  const number = Number(item[at]);
  if (!Number.isInteger(number)) return item;
  const index = numbers.indexOf(number);
  return item.with(at, index < 0 ? Math.max(number, numbers.length + 1) : index + 1);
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
