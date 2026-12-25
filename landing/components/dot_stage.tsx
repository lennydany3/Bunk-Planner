'use client';

import { useEffect, useRef } from 'react';
import { dotStage, type Stage, type View } from '@/lib/dots';

/** A picture, number or grid made of dots. It fills its box. */
export function DotStage({ view, className = '', label }: { view: View; className?: string; label?: string }) {
  const host = useRef<HTMLDivElement>(null);
  const canvas = useRef<HTMLCanvasElement>(null);
  const stage = useRef<Stage | null>(null);
  const key = JSON.stringify(view);

  useEffect(() => {
    const s = (stage.current = dotStage(canvas.current!, host.current!, JSON.parse(key)));
    return () => s.stop();
    // The stage lives as long as the element. Later views go through set().
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const shown = useRef(key);
  useEffect(() => {
    if (shown.current === key) return;
    shown.current = key;
    stage.current?.set(JSON.parse(key));
  }, [key]);

  return (
    <div ref={host} className={`stage ${className}`} {...(label ? { role: 'img', 'aria-label': label } : { 'aria-hidden': true })}>
      <canvas ref={canvas} />
    </div>
  );
}
