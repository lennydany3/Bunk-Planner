'use client';

import Image from 'next/image';
import { useEffect, useRef, useState } from 'react';
import { hash, isStill } from '@/lib/dots';

const screens = [
  { src: '/screens/week.webp', name: 'See the whole week', text: 'Every class in yellow or blue, and how many you could skip.', alt: 'Bunk week view: a timetable grid with classes marked can skip or go' },
  { src: '/screens/subjects.webp', name: 'Know every subject', text: 'Skips left in each one. Labs count for as many hours as they run.', alt: 'Bunk subjects list with skips left in each subject' },
  { src: '/screens/share.webp', name: 'Set up the whole class', text: 'One person adds the timetable. It opens for everyone who scans the code.', alt: 'Bunk share screen with a QR code that holds the timetable' },
  { src: '/screens/profile.webp', name: 'Watch the semester', text: 'One square for every hour. It asks after class and warns you early.', alt: 'Bunk profile: 179 hours in, 44 missed, with one square for each class hour' },
];

const ACROSS = 18, TIME = 480;

/** One phone, four screens. Point at a line or tap it, and the old screen breaks into squares. */
export function Screens() {
  const [active, setActive] = useState(0);
  const phone = useRef<HTMLDivElement>(null);
  const canvas = useRef<HTMLCanvasElement>(null);
  const raf = useRef(0);
  useEffect(() => () => cancelAnimationFrame(raf.current), []);

  const show = (next: number) => {
    if (next === active) return;
    cancelAnimationFrame(raf.current);
    const c = canvas.current!, g = c.getContext('2d')!;
    const image = phone.current!.querySelectorAll('img')[active];
    c.width = Math.round(image.clientWidth * devicePixelRatio);
    c.height = Math.round(image.clientHeight * devicePixelRatio);
    setActive(next);
    if (isStill() || !image.complete || !image.naturalWidth) return;

    g.drawImage(image, 0, 0, c.width, c.height);
    const size = c.width / ACROSS, down = Math.ceil(c.height / size);
    const left = Array.from({ length: ACROSS * down }, (_, i) => i);
    const start = performance.now();
    const step = (now: number) => {
      const p = (now - start) / TIME;
      for (let k = left.length - 1; k >= 0; k--) {
        const x = left[k] % ACROSS, y = Math.floor(left[k] / ACROSS);
        if (p < hash(x, y) * 0.7 + (y / down) * 0.3) continue;
        const l = Math.floor(x * size), t = Math.floor(y * size);
        g.clearRect(l, t, Math.ceil((x + 1) * size) - l, Math.ceil((y + 1) * size) - t);
        left.splice(k, 1);
      }
      if (left.length) raf.current = requestAnimationFrame(step);
    };
    raf.current = requestAnimationFrame(step);
  };

  return (
    <section className="screens">
      <div className="screens-left">
        <h2>Add your classes once. <span>Bunk does the counting.</span></h2>
        <div className="phone" ref={phone}>
          {screens.map((s, i) => (
            <Image key={s.src} src={s.src} width={780} height={1688} alt={s.alt} loading="lazy" className={i === active ? 'shown' : ''} />
          ))}
          <canvas ref={canvas} aria-hidden />
        </div>
      </div>
      <ul>
        {screens.map((s, i) => (
          <li key={s.src} className={i === active ? 'active' : ''}
            onPointerEnter={(e) => { if (e.pointerType === 'mouse') show(i); }}>
            <h3><button type="button" aria-pressed={i === active} onClick={() => show(i)}>{s.name}</button></h3>
            <p>{s.text}</p>
          </li>
        ))}
      </ul>
    </section>
  );
}
