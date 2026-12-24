// Runs the original dots.js with a fake canvas and saves what it draws.
// Usage: node test/fixtures/generate_dots_fixture.js
const fs = require('fs'), path = require('path');
const root = path.join(__dirname, '..', '..');
let now = 0, raf = null, shot = null, raster = null;
const YEL = 0xff30c4f4, BLU = 0xffff7b3d;

function context(canvas) {
  return {
    canvas, fillStyle: '', drawImage() {}, strokeRect() {}, fillText() {},
    measureText: () => ({ width: 10, actualBoundingBoxLeft: 0, actualBoundingBoxAscent: 0 }),
    createImageData: (w, h) => ({ width: w, height: h, data: new Uint8ClampedArray(w * h * 4) }),
    putImageData(im) { shot = { w: im.width, h: im.height, px: Uint32Array.from(new Uint32Array(im.data.buffer)) }; },
    getImageData(_, __, w, h) {
      const d = new Uint8ClampedArray(w * h * 4);
      for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
        const i = (y * w + x) * 4;
        if (w === 2080) { // a made up clip sheet
          const frame = Math.floor(y / 214) * 8 + Math.floor(x / 260);
          d[i] = ((x % 260) * 3 + (y % 214) * 5 + frame * 17) & 255;
        } else d[i + 3] = (x ^ y) & 32 ? 255 : 0; // a made up glyph
      }
      return { data: d };
    },
    fillRect(x, y, w, h) {
      if (!raster) return;
      const c = { '#000': 0, '#f4c430': 1, '#3d7bff': 2, '#a0a0a0': 3 }[this.fillStyle];
      for (let j = y / 4; j < (y + h) / 4; j++) for (let i = x / 4; i < (x + w) / 4; i++)
        if (i < raster.w && j < raster.h) raster.px[j * raster.w + i] = c;
    },
  };
}
const canvas = () => { const c = { width: 0, height: 0 }; const g = context(c); c.getContext = () => g; return c; };
global.window = { dotScenes: { road: { n: 40, src: 'x' } } };
global.document = { createElement: canvas, addEventListener() {} };
global.matchMedia = () => ({ matches: false });
Object.defineProperty(global, 'performance', { value: { now: () => now }, configurable: true });
global.requestAnimationFrame = (f) => { raf = f; return 1; };
global.cancelAnimationFrame = () => {};
global.Image = class { constructor() { this.width = 2080; this.height = 1070; } set src(_) { this.onload(); } };
const source = fs.readFileSync(path.join(root, 'uploads/design/reference/dots.js'), 'utf8');
(0, eval)(source);

const step = (t) => { now = t; const f = raf; f(t); };
const pack = (s) => {
  const out = Buffer.alloc(Math.ceil(s.px.length / 4));
  s.px.forEach((p, i) => { const v = p < 4 ? p : p === YEL ? 1 : p === BLU ? 2 : 0; out[i >> 2] |= v << ((i & 3) * 2); });
  return { w: s.w, h: s.h, cells: out.toString('base64') };
};
const frames = {};

now = 0; let stage = window.dotStage(canvas(), { clip: 'road', on: 1 });
step(1000); frames.clip = pack(shot);
stage.set({ text: 'abc', on: 0 });
for (const ms of [150, 380, 600]) { step(1000 + ms); frames['change' + ms] = pack(shot); }
step(2500); frames.text = pack(shot);
now = 0; window.dotStage(canvas(), { grid: [179, 223, 320], on: 1 }, { edge: false });
step(1000); frames.grid = pack(shot);
now = 0; window.dotStage(canvas(), { clip: 'road', on: 1 }, { h: 411, edge: false });
step(1000); frames.tallClip = pack(shot);
now = 0; window.dotStage(canvas(), { qr: true, on: 1 }, { h: 411, edge: false });
step(1000); frames.qr = pack(shot);

now = 0; const bar = window.slideBar(canvas(), { on: 1, text: 'a' });
step(1000); frames.slideIdle = pack(shot);
bar.pull(0.5); step(1100); frames.slideHalf = pack(shot);
now = 2000; bar.finish(() => {}); step(2210); frames.slideFilling = pack(shot);

const drawTabs = (t) => { raster = { w: 175, h: 36, px: new Uint8Array(175 * 36) }; step(t); const r = pack(raster); raster = null; return r; };
now = 0; const tabs = window.tabBar(canvas(), { i: 1, on: 1 });
frames.tabIdle = drawTabs(2000);
tabs.set({ i: 3, on: 0 });
frames.tabMoving = drawTabs(2240);
frames.tabHop = drawTabs(2460);

const h = source.match(/const hash = .*;/)[0];
const hash = new Function(h + 'return hash;')();
const hashes = [[0, 0], [1, 0], [0, 1], [7, 3], [25, 21], [174, 27], [3, 1234], [123, 45678], [2000000000, 77], [-1, 5], [4, -9]].map(([x, y]) => [x, y, hash(x, y)]);
const qr = source.match(/const QR = '([01/]+)'/)[1];
fs.writeFileSync(path.join(__dirname, 'dots_js.json'), JSON.stringify({ hashes, qr, frames }, null, 1) + '\n');
console.log(hashes, Object.entries(frames).map(([k, f]) => k + ' ' + f.w + 'x' + f.h).join(', '));
