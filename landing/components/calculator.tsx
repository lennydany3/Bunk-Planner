'use client';

import { useState } from 'react';
import { attendance } from '@/lib/attendance';
import { DotStage } from './dot_stage';

const plural = (n: number, one: string, many: string) => (n === 1 ? one : many);

function Stepper({ id, label, value, step = 1, min, max, unit = '', onChange }: {
  id: string; label: string; value: number; step?: number; min: number; max: number; unit?: string;
  onChange: (value: number) => void;
}) {
  const set = (v: number) => onChange(Math.max(min, Math.min(max, v)));
  return (
    <div className="stepper">
      <label htmlFor={id}>{label}</label>
      <button type="button" aria-label={`Less: ${label}`} disabled={value <= min} onClick={() => set(value - step)}>-</button>
      {unit ? (
        <output id={id}>{value}{unit}</output>
      ) : (
        <input id={id} inputMode="numeric" autoComplete="off" value={value}
          onFocus={(e) => e.target.select()}
          onChange={(e) => set(Number(e.target.value.replace(/\D/g, '').slice(0, 3)))} />
      )}
      <button type="button" aria-label={`More: ${label}`} disabled={value >= max} onClick={() => set(value + step)}>+</button>
    </div>
  );
}

export function Calculator() {
  const [attended, setAttended] = useState(31);
  const [missed, setMissed] = useState(6);
  const [minimum, setMinimum] = useState(75);
  const held = attended + missed;
  const { safe, skips, need, percent } = attendance(attended, held, minimum);
  const on = skips > 0;

  let words = 'No classes yet';
  let detail = 'Add what you have so far.';
  if (held && on) {
    words = plural(skips, 'skip left', 'skips left');
    detail = `Use ${plural(skips, 'it', `all ${skips}`)} and you land on ${attendance(attended, held + skips, minimum).percent}. Still safe.`;
  } else if (held && safe) {
    words = plural(need, 'class to attend', 'classes to attend');
    detail = `You're safe, but only just. Go to the next ${need === 1 ? 'one' : need} to earn a skip.`;
  } else if (held) {
    words = plural(need, 'class to attend', 'classes to attend');
    detail = `Go to the next ${need === 1 ? 'one' : need} and you're back at ${minimum}%.`;
  }

  return (
    <section className="split calculator" id="calculator">
      <div className="split-copy">
        <h2>
          How many can you skip? <span>Try your numbers.</span>
        </h2>
        <div className="steppers">
          <Stepper id="attended" label="Attended" value={attended} min={0} max={999} onChange={setAttended} />
          <Stepper id="missed" label="Missed" value={missed} min={0} max={999} onChange={setMissed} />
          <Stepper id="minimum" label="Your college wants" value={minimum} step={5} min={50} max={95} unit="%" onChange={setMinimum} />
        </div>
        <p className="small">Nothing you type leaves this page. In the app, every subject gets its own count.</p>
      </div>
      <div className="split-picture result">
        <DotStage view={{ text: held ? String(on ? skips : need) : '-', on }} />
        <div className="verdict" aria-live="polite">
          <p className="answer">
            <span className="sr">{held ? (on ? skips : need) : ''} </span>
            {words} <b className="mono">{held ? percent : ''}</b>
          </p>
          <p className="grey">{detail}</p>
        </div>
      </div>
    </section>
  );
}
