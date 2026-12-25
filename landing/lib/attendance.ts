/** The same maths as lib/utils/attendance_calculator.dart. Whole numbers only. */
export type Answer = { safe: boolean; skips: number; need: number; percent: string };
export type Hours = { a: number; t: number; u: number };

export function attendance(a: number, t: number, p: number, u = 1): Answer {
  const gap = p * t - 100 * a;
  const safe = gap <= 0;
  const skips = safe ? Math.floor(Math.floor((0 - gap) / p) / u) : 0;
  const gain = (100 - p) * u;
  const need = skips > 0 ? 0 : Math.ceil((safe ? gap + p * u : gap) / gain);
  return { safe, skips, need, percent: percentLabel(a, t, p, safe) };
}

function percentLabel(a: number, t: number, p: number, safe: boolean) {
  if (t === 0) return '-';
  let tenths = Math.floor((2000 * a + t) / (2 * t));
  // Never show the minimum itself while below it.
  if (!safe && tenths >= p * 10) tenths = p * 10 - 1;
  return `${Math.floor(tenths / 10)}.${tenths % 10}%`;
}

/** The sample week from the app: what is left of today counts as attended. */
export const subjects: Record<string, Hours> = {
  DBMS: { a: 39, t: 49, u: 1 },
  Maths: { a: 31, t: 40, u: 1 },
  OS: { a: 35, t: 48, u: 1 },
  'ML Lab': { a: 30, t: 36, u: 2 },
  Networks: { a: 44, t: 50, u: 1 },
};
const today = ['DBMS', 'Maths', 'OS', 'ML Lab'];
export const days = [
  { name: 'Wed', classes: ['DBMS', 'Maths', 'OS', 'Networks'] },
  { name: 'Thu', classes: ['DBMS', 'Maths', 'Networks'] },
  { name: 'Fri', classes: ['DBMS', 'Maths', 'Maths', 'ML Lab'] },
];

export type Missed = { name: string; missed: number; answer: Answer };
export type DaysOff = { outcome: 'none' | 'safe' | 'just' | 'below'; subjects: Missed[] };

export function daysOff(picked: number[], p = 75): DaysOff {
  if (!picked.length) return { outcome: 'none', subjects: [] };
  const last = Math.max(...picked);
  const hit: (Missed & { share: number })[] = [];
  for (const [name, { a, t, u }] of Object.entries(subjects)) {
    const count = (list: string[]) => list.filter((c) => c === name).length;
    let went = a + count(today) * u;
    let held = t + count(today) * u;
    let missed = 0;
    for (let d = 0; d <= last; d++) {
      const classes = count(days[d].classes);
      held += classes * u;
      if (picked.includes(d)) missed += classes;
      else went += classes * u;
    }
    if (missed) hit.push({ name, missed, answer: attendance(went, held, p, u), share: went / held });
  }
  hit.sort((x, y) => x.share - y.share);
  const outcome = hit.some((s) => !s.answer.safe)
    ? 'below'
    : hit.some((s) => s.answer.skips === 0) ? 'just' : 'safe';
  return { outcome, subjects: hit.map(({ name, missed, answer }) => ({ name, missed, answer })) };
}

/** Largest smaller choice that stays safe, earliest days first. */
export function smallerChoice(picked: number[], p = 75): number[] | null {
  const sorted = [...picked].sort();
  for (let size = sorted.length - 1; size > 0; size--)
    for (const choice of combinations(sorted, size))
      if (daysOff(choice, p).outcome !== 'below') return choice;
  return null;
}

function combinations(items: number[], size: number): number[][] {
  if (!size) return [[]];
  return items.flatMap((item, i) =>
    combinations(items.slice(i + 1), size - 1).map((rest) => [item, ...rest]));
}

export function dayNames(picked: number[]) {
  const names = [...picked].sort().map((d) => days[d].name);
  return names.length === 3 ? `${names[0]} to ${names[2]}` : names.join(' and ');
}
