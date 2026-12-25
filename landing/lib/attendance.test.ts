import assert from 'node:assert/strict';
import { test } from 'node:test';
import { attendance, dayNames, daysOff, smallerChoice } from './attendance.ts';

// The table in the design spec, section 7.
const rows: [number, number, number, number, string, boolean, number, number][] = [
  [39, 49, 1, 75, '79.6%', true, 3, 0],
  [31, 40, 1, 75, '77.5%', true, 1, 0],
  [35, 48, 1, 75, '72.9%', false, 0, 4],
  [30, 36, 2, 75, '83.3%', true, 2, 0],
  [44, 50, 1, 75, '88.0%', true, 8, 0],
  [39, 52, 1, 75, '75.0%', true, 0, 3],
  [31, 41, 1, 75, '75.6%', true, 0, 2],
  [39, 49, 1, 80, '79.6%', false, 0, 1],
  [31, 40, 1, 80, '77.5%', false, 0, 5],
  [30, 36, 2, 80, '83.3%', true, 0, 1],
  [39, 49, 1, 65, '79.6%', true, 11, 0],
  [0, 1, 1, 75, '0.0%', false, 0, 3],
  [1, 1, 1, 75, '100.0%', true, 0, 2],
];
for (const [a, t, u, p, percent, safe, skips, need] of rows)
  test(`${a} of ${t}, ${u} hour classes, at ${p}%`, () =>
    assert.deepEqual(attendance(a, t, p, u), { safe, skips, need, percent }));

test('no classes yet', () => assert.equal(attendance(0, 0, 75).percent, '-'));

const offs: [number[], string, string, string, string | null][] = [
  [[1], 'safe', 'Maths', '76.7%', null],
  [[2], 'just', 'Maths', '75.6%', null],
  [[1, 2], 'below', 'Maths', '73.3%', 'Thu'],
  [[0], 'below', 'OS', '72.0%', null],
  [[0, 1, 2], 'below', 'Maths', '71.1%', 'Thu'],
];
for (const [picked, outcome, name, percent, smaller] of offs)
  test(`${dayNames(picked)} off`, () => {
    const r = daysOff(picked);
    assert.equal(r.outcome, outcome);
    assert.equal(r.subjects[0].name, name);
    assert.equal(r.subjects[0].answer.percent, percent);
    if (outcome !== 'below') return;
    const choice = smallerChoice(picked);
    assert.equal(choice && dayNames(choice), smaller);
  });
