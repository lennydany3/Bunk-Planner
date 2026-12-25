'use client';

import { useEffect, useRef, useState } from 'react';
import { attendance } from '@/lib/attendance';
import { loadClip, type View } from '@/lib/dots';
import { DotStage } from './dot_stage';
import { SlideBar } from './slide_bar';

const START = { attended: 39, held: 49 };

function answer(attended: number, held: number): { view: View; lines: [string, string] } {
  const { safe, skips, need } = attendance(attended, held, 75);
  if (skips > 1) return { view: { clip: 'road', on: true }, lines: ['Skip DBMS today,', `${skips} skips left.`] };
  if (skips === 1) return { view: { clip: 'door', on: true }, lines: ['Skip DBMS once,', "it's your last one."] };
  if (safe) return { view: { clip: 'class', on: false }, lines: ['Go to DBMS today,', `attend ${need} first.`] };
  return { view: { clip: 'gate', on: false }, lines: ['Skipped DBMS,', `attend the next ${need}.`] };
}

/** The app in one move: slide to spend a skip, until the answer turns blue. */
export function Hero() {
  const [held, setHeld] = useState(START.held);
  const { view, lines } = answer(START.attended, held);
  const { safe, percent } = attendance(START.attended, held, 75);
  const again = useRef<HTMLButtonElement>(null);

  // The next pictures, once the first one had its turn.
  useEffect(() => {
    if (held !== START.held) return;
    const timer = setTimeout(() => ['door', 'class'].forEach((c) => loadClip(c as 'door').catch(() => {})), 2500);
    return () => clearTimeout(timer);
  }, [held]);
  useEffect(() => {
    if (held === START.held + 3) loadClip('gate').catch(() => {});
    if (!safe) again.current?.focus({ preventScroll: true });
  }, [held, safe]);

  return (
    <section className="hero">
      <div className="hero-copy" data-keep>
        <h1>
          Can you skip it? <span>Know in a second.</span>
        </h1>
        <p>Bunk counts your attendance and gives one plain answer for every class.</p>
      </div>
      <DotStage view={view} className="hero-stage" />
      <div className="demo" data-keep>
        <p className="mono grey">
          DBMS, {START.attended} of {held} attended <b>{percent}</b>
        </p>
        <p className="answer" aria-live="polite">
          {lines[0]} <span>{lines[1]}</span>
        </p>
        {safe ? (
          <SlideBar text={view.on ? 'Slide to skip' : 'Slide to skip anyway'} on={view.on} onDone={() => setHeld((h) => h + 1)} />
        ) : (
          <button ref={again} type="button" className="button second" onClick={() => setHeld(START.held)}>
            Undo all of that
          </button>
        )}
      </div>
    </section>
  );
}
