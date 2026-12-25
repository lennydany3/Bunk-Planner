import { hash, isStill } from './dots.ts';

/** Slide to skip: dots gather behind the handle, then squares fill the bar. */
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map((v) => (v + 0.5) / 16);
const ARROW = ['..#....', '..##...', '..###..', '..####.', '..###..', '..##...', '..#....'];
export const HANDLE = 56;

export function slideEngine(canvas: HTMLCanvasElement, on: boolean, onFade: (opacity: number) => void) {
  const g = canvas.getContext('2d')!, small = document.createElement('canvas'), s = small.getContext('2d')!;
  let yellow = on, w = 0, W = 0, H = 0, k = 1, image: ImageData, px: Uint32Array;
  let p = 0, to = 0, held = false, endAt = 0, done: (() => void) | null = null, nudge = -1e6;
  let raf = 0, last = 0, dead = false, seen = true, dirty = true;

  function layout() {
    k = devicePixelRatio || 1;
    w = canvas.clientWidth;
    if (!w) return;
    canvas.width = Math.round(w * k);
    canvas.height = Math.round(HANDLE * k);
    W = Math.ceil(w / 2);
    H = HANDLE / 2;
    small.width = W;
    small.height = H;
    image = s.createImageData(W, H);
    px = new Uint32Array(image.data.buffer);
    dirty = true;
  }

  function draw(now: number) {
    const still = isStill(), t = still ? 0 : now / 1000, n = (now - nudge) / 1000;
    const hop = n < 0.9 && !still ? Math.abs(Math.sin(n * 7)) * 20 * (1 - n / 0.9) : 0;
    const x0 = p * (w - HANDLE) + hop, mid = (x0 + HANDLE / 2) / 2;
    const end = endAt ? Math.min(1, (now - endAt) / 420) : 0;
    const ink = yellow ? 0xff30c4f4 : 0xffff7b3d;
    for (let y = 0; y < H; y++)
      for (let x = 0; x < W; x++) {
        const d = mid - x, wave = Math.sin(x * 0.16 - t * 5 + Math.sin(y * 0.4 + t * 2)) * 0.5 + 0.5;
        let a;
        if (d > 0) a = Math.min(1, 0.42 + 0.7 * Math.exp(-d / 26) + p * 0.5) - wave * 0.3 * (1 - p);
        else {
          a = Math.max(Math.exp(d / (5 + p * 12)) * 0.75, Math.max(0, Math.sin(x * 0.055 - t * 2.6)) ** 6 * 0.24 * (1 - p));
          if (hash(x >> 1, (y >> 1) + ((t * 9) | 0) * 17) > 0.9 - p * 0.12 && d > -34) a += 0.34 * (1 + d / 34);
        }
        const lit = a > BAYER[(y & 3) * 4 + (x & 3)] || (end > 0 && hash((x / 7) | 0, ((y / 7) | 0) + 40) < end * 1.25);
        px[y * W + x] = lit ? ink : 0xff000000;
      }
    s.putImageData(image, 0, 0);
    g.setTransform(k, 0, 0, k, 0, 0);
    g.imageSmoothingEnabled = false;
    g.drawImage(small, 0, 0, W * 2, H * 2);
    g.strokeStyle = '#8f8f8f';
    g.strokeRect(0.5, 0.5, w - 1, HANDLE - 1);
    const x = Math.round(x0);
    g.fillStyle = '#fff';
    g.fillRect(x, 0, HANDLE, HANDLE);
    g.fillStyle = '#000';
    for (const o of [12, 24])
      ARROW.forEach((row, j) => [...row].forEach((c, i) => { if (c === '#') g.fillRect(x + o + i * 3, 17 + j * 3, 3, 3); }));
    onFade(Math.max(0, 1 - p * 2.6));
  }

  function loop(now: number) {
    if (dead) return;
    raf = requestAnimationFrame(loop);
    const fast = held || endAt > 0 || Math.abs(p - to) > 0.002 || now - nudge < 900;
    if (!w || (!dirty && !fast && (!seen || isStill())) || now - last < (fast ? 12 : 66)) return;
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    dirty = false;
    p += (to - p) * (isStill() ? 1 : Math.min(1, dt * (held ? 40 : 13)));
    if (endAt && now - endAt > (isStill() ? 0 : 460)) {
      const run = done;
      done = null;
      endAt = 0;
      p = to = 0;
      dirty = true;
      run?.();
    }
    draw(now);
  }

  const resize = new ResizeObserver(layout);
  resize.observe(canvas);
  const near = new IntersectionObserver((e) => { seen = e[e.length - 1].isIntersecting; });
  near.observe(canvas);
  raf = requestAnimationFrame(loop);

  const finish = (run: () => void) => {
    if (endAt) return;
    held = false;
    to = 1;
    done = run;
    endAt = performance.now();
  };
  return {
    color(value: boolean) { yellow = value; dirty = true; },
    pull(px: number) { if (!endAt) { held = true; to = Math.max(0, Math.min(1, px / (w - HANDLE))); } },
    drop(run: () => void) {
      if (endAt) return;
      held = false;
      if (to > 0.82) return finish(run);
      if (to < 0.02) nudge = performance.now();
      to = 0;
    },
    finish,
    stop() { dead = true; cancelAnimationFrame(raf); resize.disconnect(); near.disconnect(); },
  };
}
