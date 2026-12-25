'use client';

import { useState } from 'react';

export function MotionToggle() {
  const [off, setOff] = useState(false);
  return (
    <button type="button" className="link" onClick={() => {
      document.documentElement.dataset.motion = off ? 'on' : 'off';
      setOff(!off);
    }}>
      {off ? 'Play the pictures' : 'Pause the pictures'}
    </button>
  );
}
