'use client';

import { useEffect, useState } from 'react';

const links = [['calculator', 'Calculator'], ['days-off', 'Days off'], ['questions', 'Questions']];

/** The links at the top. The part you are reading is underlined. */
export function PageNav() {
  const [here, setHere] = useState('');
  useEffect(() => {
    // Only the section that crosses the middle of the window counts.
    const watch = new IntersectionObserver((entries) => {
      for (const e of entries) {
        if (e.isIntersecting) setHere(e.target.id);
        else setHere((h) => (h === e.target.id ? '' : h));
      }
    }, { rootMargin: '-50% 0px -50% 0px' });
    links.forEach(([id]) => watch.observe(document.getElementById(id)!));
    return () => watch.disconnect();
  }, []);

  return (
    <nav aria-label="Page">
      {links.map(([id, name]) => (
        <a key={id} href={`#${id}`} aria-current={here === id ? 'location' : undefined}>{name}</a>
      ))}
      <a href="#get" className="button main">Get Bunk</a>
    </nav>
  );
}
