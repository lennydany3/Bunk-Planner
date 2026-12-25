/** Greyscale loops turned into live one-colour dots. Ported from the app's dots.js. */
export type ClipName = 'road' | 'door' | 'class' | 'train' | 'gate';
export type View = { on: boolean } & (
  | { clip: ClipName }
  | { text: string }
  | { grid: [went: number, held: number, total: number] }
);

const FW = 260, FH = 214, COLS = 8, SQ = 10, TILE = 13;
const YELLOW = 0xff30c4f4, BLUE = 0xffff7b3d, BLACK = 0xff000000; // ABGR
const FRAMES: Record<ClipName, number> = { road: 40, door: 32, class: 24, train: 40, gate: 32 };
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map((v) => (v + 0.5) * 16);

export function hash(x: number, y: number) {
  let n = Math.imul(x | 0, 374761393) + Math.imul(y | 0, 668265263);
  n = Math.imul(n ^ (n >>> 13), 1274126177);
  return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
}

export const isStill = () =>
  matchMedia('(prefers-reduced-motion: reduce)').matches ||
  document.documentElement.dataset.motion === 'off';

const clips: Partial<Record<ClipName, Promise<Uint8Array[]>>> = {};
const ready: Partial<Record<ClipName, Uint8Array[]>> = {};

export function loadClip(name: ClipName) {
  return (clips[name] ??= (async () => {
    const image = new Image();
    image.src = `/scenes/${name}.jpg`;
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = FW;
    canvas.height = FH;
    const g = canvas.getContext('2d', { willReadFrequently: true })!;
    const frames: Uint8Array[] = [];
    for (let i = 0; i < FRAMES[name]; i++) {
      g.drawImage(image, -(i % COLS) * FW, -Math.floor(i / COLS) * FH);
      const d = g.getImageData(0, 0, FW, FH).data;
      const out = new Uint8Array(FW * FH);
      for (let k = 0; k < out.length; k++) out[k] = d[k * 4];
      frames.push(out);
      // Give the page a breath, so scrolling never waits for a picture.
      if (i % 8 === 7) await new Promise((done) => setTimeout(done));
    }
    return (ready[name] = frames);
  })().catch((error) => {
    delete clips[name];
    throw error;
  }));
}

/** How the wide hero places each clip: zoom, how far it moves right to clear the
 * headline (as a share of its width), and where in the spare height. */
const WIDE: Record<ClipName, [zoom: number, shift: number, y: number]> = {
  road: [1, 0.19, 0.6],
  door: [1, 0.16, 0.5],
  class: [1, 0.12, 0.6],
  train: [1, 0.1, 0.5],
  gate: [1, 0.16, 0.5],
};

export type Stage = { set(view: View): void; stop(): void };

/** Draws into [canvas] and fills [host]. Elements with data-keep next to an
 * absolutely placed host stay clear: the picture thins out around them. */
export function dotStage(canvas: HTMLCanvasElement, host: HTMLElement, first: View): Stage {
  const g = canvas.getContext('2d')!;
  let W = 0, H = 0, wide = false, ratio = 1;
  let image: ImageData, px: Uint32Array, now0: Uint8Array, before: Uint8Array;
  let mask: Float32Array | null = null;
  let heat = new Float32Array(0), hot = false;
  let view: View = { text: '', on: first.on }, old: View | null = null, wanted: View = first;
  let t0 = 0, clock = 0.45, last = 0, raf = 0, dead = false, seen = false, dirty = true;
  let glyphs: Record<string, Uint8Array> = {};
  let gapKey = '', gaps = new Set<number>();

  function layout() {
    const w = host.clientWidth;
    if (!w) return;
    ratio = devicePixelRatio || 1;
    const cell = 'grid' in wanted ? Math.max(1, w / 760) : Math.max(1.5, w / 480); // the grid is a low strip
    const size = Math.max(1, Math.round(cell * ratio)); // whole device pixels keep the dots even
    W = Math.ceil((w * ratio) / size);
    if ('grid' in wanted) H = Math.ceil(wanted.grid[2] / Math.floor(W / TILE)) * TILE;
    else H = Math.ceil((host.clientHeight * ratio) / size);
    if (!H) return;
    canvas.width = W;
    canvas.height = H;
    canvas.style.width = `${(W * size) / ratio}px`;
    canvas.style.height = `${(H * size) / ratio}px`;
    if ('grid' in wanted) host.style.height = canvas.style.height;
    image = g.createImageData(W, H);
    px = new Uint32Array(image.data.buffer);
    now0 = new Uint8Array(W * H);
    before = new Uint8Array(W * H);
    heat = new Float32Array(Math.ceil(W / SQ) * Math.ceil(H / SQ));
    glyphs = {};
    wide = getComputedStyle(host).position === 'absolute';
    mask = wide ? clearings(size / ratio) : null;
    dirty = true;
  }

  function clearings(cell: number) {
    const o = host.getBoundingClientRect();
    const boxes = [...host.parentElement!.querySelectorAll('[data-keep]')].map((el) => {
      const b = el.getBoundingClientRect();
      // Nothing shows in the thin strip left of the words.
      return [-1e4, b.top - o.top, b.right - o.left, b.bottom - o.top].map((v) => v / cell);
    });
    const out = new Float32Array(W * H);
    for (let y = 0, i = 0; y < H; y++)
      for (let x = 0; x < W; x++, i++) {
        let near = 1e9;
        for (const [l, t, r, b] of boxes)
          near = Math.min(near, Math.hypot(Math.max(l - x, x - r, 0), Math.max(t - y, y - b, 0)));
        const q = Math.min(1, Math.max(0, (near - 5) / 48));
        out[i] = q * q * (3 - 2 * q);
      }
    return out;
  }

  function glyph(text: string) {
    if (glyphs[text]) return glyphs[text];
    const k = document.createElement('canvas');
    k.width = W;
    k.height = H;
    const c = k.getContext('2d', { willReadFrequently: true })!;
    const family = getComputedStyle(canvas).fontFamily;
    let size = H * 1.2;
    c.font = `500 ${size}px ${family}`;
    const width = c.measureText(text).width;
    if (width > W * 0.88) size *= (W * 0.88) / width;
    c.font = `500 ${size}px ${family}`;
    c.textAlign = 'center';
    c.fillText(text, W / 2, (H + c.measureText(text).actualBoundingBoxAscent) / 2);
    const d = c.getImageData(0, 0, W, H).data;
    const out = new Uint8Array(W * H);
    for (let i = 0; i < out.length; i++) out[i] = d[i * 4 + 3];
    return (glyphs[text] = out);
  }

  function drawText(text: string, out: Uint8Array) {
    const m = glyph(text), t = clock;
    for (let y = 0, i = 0; y < H; y++)
      for (let x = 0; x < W; x++, i++) {
        const w = Math.sin(x * 0.045 + t * 0.9 + Math.sin(y * 0.06 + t * 0.5) * 1.6) * Math.cos(y * 0.05 - t * 0.7);
        out[i] = m[i] > 128 ? 178 + w * 76 : Math.max(0, w * 60 - 22) * (1 - (x / W) * 0.3);
      }
  }

  // One square for each class hour: solid went, hollow missed, dot to come.
  function drawGrid([went, held, total]: [number, number, number], out: Uint8Array) {
    const cols = Math.floor(W / TILE), left = (W - cols * TILE) >> 1, t = clock;
    out.fill(0);
    if (gapKey !== `${went}:${held}`) {
      gapKey = `${went}:${held}`;
      const rank = (i: number) => hash(i, 77) + hash(i >> 2, 5) * 0.8;
      gaps = new Set(Array.from({ length: held }, (_, i) => i).sort((a, b) => rank(a) - rank(b)).slice(0, held - went));
    }
    const squares = Math.ceil(total / cols) * cols; // no half-empty last row
    for (let i = 0; i < squares; i++) {
      const c = i % cols, r = (i / cols) | 0;
      const wave = 0.5 + 0.5 * Math.sin(c * 0.42 + r * 0.55 - t * 2.1);
      const next = i === held && Math.sin(t * 5) > 0;
      for (let y = 1; y < TILE - 1; y++)
        for (let x = 1; x < TILE - 1; x++) {
          const edge = x === 1 || y === 1 || x === TILE - 2 || y === TILE - 2;
          const mid = x > 4 && x < 8 && y > 4 && y < 8;
          let l;
          if (next) l = 255;
          else if (i >= held) l = mid ? 255 : 0;
          else if (gaps.has(i)) l = edge ? 255 : 0;
          else l = 255 - wave * wave * 150 * ((x + y) / (2 * TILE));
          out[(r * TILE + y) * W + left + c * TILE + x] = l;
        }
    }
  }

  function drawClip(name: ClipName, out: Uint8Array) {
    const frames = ready[name];
    if (!frames) return void out.fill(0);
    const f = frames[Math.floor(clock * 12) % frames.length];
    const [zoom, shift, fy] = wide ? WIDE[name] : [1, 0, 0.5];
    const z = Math.max(W / FW, H / FH) * zoom;
    const ox = wide ? -shift * FW : (FW - W / z) / 2, oy = (FH - H / z) * fy;
    for (let y = 0, i = 0; y < H; y++) {
      const sy = Math.min(FH - 1.001, oy + y / z), y0 = sy | 0, v = sy - y0, row = y0 * FW;
      for (let x = 0; x < W; x++, i++) {
        const sx = Math.min(FW - 1.001, Math.abs(ox + x / z)), x0 = sx | 0, u = sx - x0, k = row + x0;
        const top = f[k] + (f[k + 1] - f[k]) * u, low = f[k + FW] + (f[k + FW + 1] - f[k + FW]) * u;
        out[i] = top + (low - top) * v;
      }
    }
  }

  function grey(v: View, out: Uint8Array) {
    if ('text' in v) drawText(v.text, out);
    else if ('grid' in v) drawGrid(v.grid, out);
    else drawClip(v.clip, out);
    if (mask) for (let i = 0; i < out.length; i++) out[i] *= mask[i];
  }

  function draw(now: number) {
    grey(view, now0);
    const p = old ? (now - t0) / 760 : 2;
    if (p >= 1) old = null;
    if (old) grey(old, before);
    const c1 = view.on ? YELLOW : BLUE, c0 = old?.on === undefined ? c1 : old.on ? YELLOW : BLUE;
    const tick = Math.floor(clock / 0.42), across = Math.ceil(W / SQ), eaten = !('grid' in view);
    for (let y = 0, i = 0; y < H; y++) {
      const by = (y / SQ) | 0, fromEnd = H - y;
      for (let x = 0; x < W; x++, i++) {
        const bx = (x / SQ) | 0, level = BAYER[(y & 3) * 4 + (x & 3)];
        let on = now0[i] > level, col = c1, coarse = 0, src = now0;
        if (old) {
          // Each square goes old picture, coarse squares, new picture.
          const q = (p - (hash(bx, by) * 0.5 + ((by * SQ) / H) * 0.18) * 0.75) / 0.48;
          if (q <= 0) { on = before[i] > level; col = c0; }
          else if (q < 1) {
            coarse = q < 0.22 || q > 0.78 ? 5 : 10;
            if (q < 0.5) { src = before; col = c0; }
          }
        } else if (hot) {
          const h = heat[by * across + bx];
          if (h > 0.25) coarse = h > 0.6 ? 10 : 5;
        }
        if (coarse) {
          const X = Math.min(W - 1, ((x / coarse) | 0) * coarse + (coarse >> 1));
          const Y = Math.min(H - 1, ((y / coarse) | 0) * coarse + (coarse >> 1));
          on = src[Y * W + X] > 60 + hash(X, Y + 7) * 120;
        }
        if (on && eaten && fromEnd <= SQ * 2) {
          const e = Math.floor(fromEnd / SQ);
          if (hash(bx, e * 31 + (((tick + ((hash(bx, 5) * 9) | 0)) / 9) | 0)) < (e === 0 ? 0.62 : 0.2)) on = false;
        }
        px[i] = on ? col : BLACK;
      }
    }
    g.putImageData(image, 0, 0);
  }

  function loop(now: number) {
    if (dead) return;
    raf = requestAnimationFrame(loop);
    if (!seen || !W || !H) return;
    const still = isStill(), passed = now - last;
    if (!dirty && (still || passed < (old ? 24 : hot ? 40 : 82))) return;
    last = now;
    dirty = false;
    const dt = Math.min(0.1, passed / 1000);
    if (!still) clock += dt;
    if (hot) {
      hot = false;
      for (let i = 0; i < heat.length; i++) if (heat[i] > 0) { heat[i] -= dt * 1.3; hot = true; }
    }
    draw(now);
  }

  function show(next: View) {
    if (dead || wanted !== next) return;
    if (!isStill()) { old = view; t0 = performance.now(); }
    view = next;
    dirty = true;
  }

  function set(next: View) {
    wanted = next;
    if (!seen) return; // the picture is fetched when the stage comes near
    if ('clip' in next && !ready[next.clip]) loadClip(next.clip).then(() => show(next), () => {});
    else show(next);
  }

  function move(e: PointerEvent) {
    if (e.pointerType !== 'mouse' || !W || isStill()) return;
    const o = canvas.getBoundingClientRect(), k = W / o.width / SQ;
    const cx = (e.clientX - o.left) * k, cy = (e.clientY - o.top) * k, across = Math.ceil(W / SQ);
    for (let y = Math.max(0, (cy - 3) | 0); y < Math.min(Math.ceil(H / SQ), cy + 3); y++)
      for (let x = Math.max(0, (cx - 3) | 0); x < Math.min(across, cx + 3); x++) {
        const d = Math.hypot(x + 0.5 - cx, y + 0.5 - cy);
        if (d < 3) { heat[y * across + x] = Math.max(heat[y * across + x], 1.15 - d / 3 - hash(x, y) * 0.3); hot = true; }
      }
  }

  const resize = new ResizeObserver(layout);
  resize.observe(host);
  const near = new IntersectionObserver((entries) => {
    const was = seen;
    seen = entries[entries.length - 1].isIntersecting;
    if (seen && !was && view !== wanted) set(wanted);
  }, { rootMargin: '200px' });
  near.observe(host);
  const area = host.parentElement!;
  area.addEventListener('pointermove', move);
  document.fonts.load(`500 40px ${getComputedStyle(canvas).fontFamily}`).then(() => { if (!dead) layout(); }, () => {});
  raf = requestAnimationFrame(loop);

  return {
    set,
    stop() {
      dead = true;
      cancelAnimationFrame(raf);
      resize.disconnect();
      near.disconnect();
      area.removeEventListener('pointermove', move);
    },
  };
}
