'use client';

import { useEffect, useRef } from 'react';
import { slideEngine } from '@/lib/slide';

/** Drag it past the end to run [onDone]. Enter, Space and screen readers finish it at once. */
export function SlideBar({ text, on, onDone }: { text: string; on: boolean; onDone: () => void }) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const label = useRef<HTMLSpanElement>(null);
  const engine = useRef<ReturnType<typeof slideEngine> | null>(null);
  const from = useRef<number | null>(null);
  const first = useRef(on);

  useEffect(() => {
    const e = (engine.current = slideEngine(canvas.current!, first.current, (o) => {
      if (label.current) label.current.style.opacity = String(o);
    }));
    return () => e.stop();
  }, []);
  useEffect(() => engine.current?.color(on), [on]);

  const drop = () => {
    if (from.current === null) return;
    from.current = null;
    engine.current?.drop(onDone);
  };

  return (
    <button
      type="button"
      className="slide"
      onPointerDown={(e) => {
        if (e.button) return;
        from.current = e.clientX;
        e.currentTarget.setPointerCapture(e.pointerId);
      }}
      onPointerMove={(e) => {
        if (from.current !== null) engine.current?.pull(e.clientX - from.current);
      }}
      onPointerUp={drop}
      onPointerCancel={() => {
        from.current = null;
        engine.current?.pull(0);
        engine.current?.drop(onDone);
      }}
      onClick={(e) => {
        if (e.detail === 0) engine.current?.finish(onDone); // keyboard or screen reader
      }}
    >
      <canvas ref={canvas} aria-hidden />
      <span ref={label}>{text}</span>
    </button>
  );
}
