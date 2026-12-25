'use client';

import { useState } from 'react';
import { dayNames, days, daysOff, smallerChoice } from '@/lib/attendance';
import type { View } from '@/lib/dots';
import { DotStage } from './dot_stage';

export function DaysOff() {
  const [picked, setPicked] = useState<number[]>([1]);
  const { outcome, subjects } = daysOff(picked);
  const names = dayNames(picked);
  const smaller = outcome === 'below' ? smallerChoice(picked) : null;

  const looks: Record<typeof outcome, [View, string, string]> = {
    none: [{ clip: 'train', on: true }, 'Pick your days,', "see if it's safe."],
    safe: [{ clip: 'train', on: true }, `Take ${names} off,`, 'you stay safe.'],
    just: [{ clip: 'door', on: true }, `Take ${names} off,`, 'only just safe.'],
    below: [{ clip: 'gate', on: false }, `Not ${names},`, `${subjects[0]?.name} hits ${subjects[0]?.answer.percent}.`],
  };
  const [view, one, two] = looks[outcome];

  return (
    <section className="split days" id="days-off">
      <div className="split-picture">
        <DotStage view={view} />
      </div>
      <div className="split-copy">
        <h2>
          Going home? <span>Check first.</span>
        </h2>
        <p>Pick the days you want off and see what happens to every subject, before you book the train.</p>
        <fieldset>
          <legend className="sr">Days off</legend>
          {days.map((day, i) => (
            <label key={day.name} className="day">
              <span>{day.name}</span>
              <span className="mono">{picked.includes(i) ? 'off' : 'class'}</span>
              <input type="checkbox" checked={picked.includes(i)}
                onChange={() => setPicked((p) => (p.includes(i) ? p.filter((d) => d !== i) : [...p, i]))} />
            </label>
          ))}
        </fieldset>
        <div aria-live="polite" className="outcome">
          <p className="answer">{one} <span>{two}</span></p>
          <p className="mono grey">
            {subjects.length ? `Uses ${subjects.map((s) => `${s.missed} ${s.name}`).join(', ')}` : 'A sample week, at 75%'}
          </p>
        </div>
        <div className="smaller">
          {smaller && (
            <button type="button" className="button main" onClick={() => setPicked(smaller)}>
              Take {dayNames(smaller)} only
            </button>
          )}
        </div>
      </div>
    </section>
  );
}
