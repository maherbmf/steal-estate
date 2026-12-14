// All textures are generated here from code (no image files).
import * as THREE from 'three';
import { rnd, rr, ri, pick, fbm, noise2, canvas, toTex, texSet, heightToNormal, pixels, clamp, lerp } from './util.js';

const cache = {};
const once = (k, f) => cache[k] || (cache[k] = f());

// ---------------- plaster facade (white, tinted by material colour). UV covers one whole facade.
export const plaster = () => once('plaster', () => {
  const W = 1024, H = 1024;
  const hc = canvas(W, H), hg = hc.getContext('2d');
  const col = canvas(W, H), cg = col.getContext('2d');
  const hv = new Float32Array(W * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const n = fbm(x / 128, y / 128, 5, 8, 3);
    const fine = noise2(x / 3, y / 3, 1024, 9);
    hv[y * W + x] = n * 0.7 + fine * 0.3;
  }
  pixels(cg, W, H, (x, y) => {
    const n = hv[y * W + x];
    const blot = fbm(x / 220 + 3, y / 220, 4, 4, 11);
    let v = 225 + (n - 0.5) * 40 - Math.max(0, blot - 0.55) * 90;
    // grime: bottom band and drips under ledges
    const yy = y / H;
    const grime = Math.max(0, (yy - 0.82) / 0.18) ** 1.5 * 70 * (0.6 + fbm(x / 40, y / 90, 3, 32, 5) * 0.8);
    const drip = Math.max(0, fbm(x / 9, y / 260, 3, 128, 21) - 0.62) * 140 * (0.4 + 0.6 * (1 - yy));
    v -= grime + drip;
    return [v + 6, v + 2, v - 6];
  });
  // a few cracks and patches where stone shows through
  cg.lineCap = 'round';
  for (let i = 0; i < 6; i++) {
    let x = rr(0, W), y = rr(0, H); cg.strokeStyle = 'rgba(70,55,40,0.35)'; cg.lineWidth = rr(1, 2.2); cg.beginPath(); cg.moveTo(x, y);
    for (let k = 0; k < 9; k++) { x += rr(-18, 18); y += rr(4, 22); cg.lineTo(x, y); } cg.stroke();
  }
  for (let i = 0; i < 3; i++) {
    const px = rr(60, W - 200), py = rr(80, H - 260), pw = rr(90, 170), ph = rr(60, 120);
    cg.save(); cg.beginPath(); cg.ellipse(px + pw / 2, py + ph / 2, pw / 2, ph / 2, rr(-0.4, 0.4), 0, 7); cg.clip();
    for (let r = 0; r < 8; r++) for (let c = 0; c < 6; c++) {
      cg.fillStyle = `hsl(${rr(18, 30)},${rr(25, 40)}%,${rr(48, 62)}%)`;
      cg.fillRect(px + c * 34 + (r % 2) * 17 - 10, py + r * 17, 31, 14);
    }
    cg.restore();
  }
  pixels(hg, W, H, (x, y) => { const v = hv[y * W + x] * 255; return [v, v, v]; });
  return { map: toTex(col), normalMap: heightToNormal(hc, 3.0) };
});

// ---------------- dressed stone blocks (canal walls, plinths, quoins)
export const stone = (rep = [1, 1]) => once('stone' + rep, () => {
  const W = 512, H = 512, rows = 6, cols = 4;
  const blocks = [];
  for (let r = 0; r < rows; r++) { let x = (r % 2) * -64; while (x < W) { const bw = rr(100, 150); blocks.push([x, r * H / rows, bw, H / rows, rr(0, 1)]); x += bw; } }
  return texSet(W, H, (g) => {
    g.fillStyle = '#8f8574'; g.fillRect(0, 0, W, H);
    for (const [x, y, w, h, t] of blocks) {
      const L = 62 + t * 14;
      for (const ox of [0, W, -W]) {
        g.fillStyle = `hsl(${32 + t * 10},${12 + t * 8}%,${L}%)`; g.beginPath(); g.roundRect(x + 3 + ox, y + 3, w - 6, h - 6, 6); g.fill();
      }
    }
    pixels2(g, W, H, (x, y, c) => { const n = fbm(x / 24, y / 24, 4, 21, 2) - 0.5; const m = fbm(x / 90, y / 90, 3, 6, 8); const moss = Math.max(0, m - 0.62) * 3; return [c[0] + n * 50 - moss * 40, c[1] + n * 50 + moss * 10, c[2] + n * 44 - moss * 50]; });
  }, (g) => {
    g.fillStyle = '#303030'; g.fillRect(0, 0, W, H);
    for (const [x, y, w, h] of blocks) for (const ox of [0, W, -W]) {
      const gr = g.createLinearGradient(0, y, 0, y + h); gr.addColorStop(0, '#c8c8c8'); gr.addColorStop(0.5, '#e0e0e0'); gr.addColorStop(1, '#b0b0b0');
      g.fillStyle = gr; g.beginPath(); g.roundRect(x + 4 + ox, y + 4, w - 8, h - 8, 10); g.fill();
    }
    pixels2(g, W, H, (x, y, c) => { const n = (fbm(x / 10, y / 10, 3, 51, 4) - 0.5) * 70; return [c[0] + n, c[0] + n, c[0] + n]; });
  }, { repeat: rep, strength: 4 });
});

// helper: per-pixel modify an existing canvas
function pixels2(g, w, h, fn) {
  const im = g.getImageData(0, 0, w, h); const d = im.data;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = (y * w + x) * 4; const c = fn(x, y, [d[i], d[i + 1], d[i + 2], d[i + 3]]);
    d[i] = c[0]; d[i + 1] = c[1]; d[i + 2] = c[2]; if (c.length > 3) d[i + 3] = c[3];
  }
  g.putImageData(im, 0, 0);
}
export { pixels2 };

// ---------------- brick (chimneys)
export const brick = () => once('brick', () => {
  const W = 256, H = 256;
  return texSet(W, H, (g) => {
    g.fillStyle = '#b8ab98'; g.fillRect(0, 0, W, H);
    for (let r = 0; r < 8; r++) for (let c = -1; c < 5; c++) {
      g.fillStyle = `hsl(${rr(8, 18)},${rr(40, 55)}%,${rr(34, 46)}%)`; g.fillRect(c * 64 + (r % 2) * 32 + 2, r * 32 + 2, 60, 28);
    }
  }, (g) => {
    g.fillStyle = '#404040'; g.fillRect(0, 0, W, H);
    for (let r = 0; r < 8; r++) for (let c = -1; c < 5; c++) { g.fillStyle = '#d0d0d0'; g.fillRect(c * 64 + (r % 2) * 32 + 3, r * 32 + 3, 58, 26); }
  }, { strength: 3 });
});

// ---------------- painted wood planks (doors, shutters, benches, crates, boats)
export const wood = (hue = 28, sat = 45, lit = 42, planks = 6, rep = [1, 1]) => once(`wood${hue},${sat},${lit},${planks},${rep}`, () => {
  const W = 256, H = 512;
  return texSet(W, H, (g) => {
    pixels(g, W, H, (x, y) => {
      const p = Math.floor(x / (W / planks)); const t = (x % (W / planks)) / (W / planks);
      const grain = Math.sin((y / 7 + fbm(x / 40 + p * 3, y / 160, 3, 8, p) * 18)) * 0.5 + 0.5;
      const pv = noise2(p * 7.3, 1, 64, 5) * 10 - 5;
      let l = lit + pv + grain * 7 - (t < 0.04 || t > 0.96 ? 16 : 0);
      const c = new THREE.Color().setHSL(hue / 360, sat / 100, clamp(l / 100));
      return [c.r * 255, c.g * 255, c.b * 255];
    });
  }, (g) => {
    pixels(g, W, H, (x, y) => {
      const t = (x % (W / planks)) / (W / planks);
      const grain = Math.sin((y / 7 + fbm(x / 40, y / 160, 3, 8, 1) * 18)) * 20;
      const v = (t < 0.05 || t > 0.95 ? 40 : 170) + grain; return [v, v, v];
    });
  }, { repeat: rep, strength: 3 });
});

// ---------------- grass ground (tiles every 8 m)
export const grass = () => once('grass', () => {
  const W = 1024, H = 1024;
  return texSet(W, H, (g) => {
    pixels(g, W, H, (x, y) => {
      const n = fbm(x / 160, y / 160, 5, 6, 31);
      const m = fbm(x / 30, y / 30, 3, 34, 7);
      const fine = noise2(x / 1.5, y / 1.5, 683, 2);
      const dirt = clamp((fbm(x / 200 + 7, y / 200, 3, 5, 41) - 0.63) * 6);
      const c = new THREE.Color().setHSL(lerp(0.24, 0.27, n), lerp(0.42, 0.58, m), lerp(0.28, 0.44, n * 0.6 + fine * 0.4));
      const d = new THREE.Color(0.48, 0.38, 0.25);
      c.lerp(d, dirt * 0.8);
      return [c.r * 255, c.g * 255, c.b * 255];
    });
  }, (g) => { pixels(g, W, H, (x, y) => { const v = noise2(x / 1.5, y / 1.5, 683, 2) * 160 + fbm(x / 20, y / 20, 3, 51, 3) * 90; return [v, v, v]; }); },
  { strength: 2 });
});

// ---------------- packed earth / mortar under cobbles
export const dirt = () => once('dirt', () => texSet(512, 512, (g, W, H) => {
  pixels(g, W, H, (x, y) => { const n = fbm(x / 40, y / 40, 5, 13, 9); const f = noise2(x / 2, y / 2, 256, 3); const v = 90 + n * 60 + f * 25; return [v * 1.05, v * 0.93, v * 0.78]; });
}, (g, W, H) => { pixels(g, W, H, (x, y) => { const v = noise2(x / 2, y / 2, 256, 3) * 200 + fbm(x / 30, y / 30, 3, 17, 9) * 55; return [v, v, v]; }); }, { strength: 3 }));

// ---------------- cobble surface detail (applied to each instanced cobble)
export const cobble = () => once('cobble', () => texSet(256, 256, (g, W, H) => {
  pixels(g, W, H, (x, y) => { const n = fbm(x / 20, y / 20, 4, 13, 77); const sp = noise2(x / 1.3, y / 1.3, 197, 4); const v = 200 + (n - 0.5) * 70 + (sp - 0.5) * 40; return [v, v * 0.97, v * 0.92]; });
}, (g, W, H) => { pixels(g, W, H, (x, y) => { const v = fbm(x / 12, y / 12, 4, 21, 77) * 200 + noise2(x / 1.3, y / 1.3, 197, 4) * 50; return [v, v, v]; }); }, { strength: 2.5 }));

// ---------------- leaf cluster card (alpha) for trees and bushes
export const leaves = (hue = 0.27) => once('leaves' + hue, () => {
  const W = 512, H = 512;
  const c = canvas(W, H), g = c.getContext('2d');
  const hc = canvas(W, H), hg = hc.getContext('2d'); hg.fillStyle = '#000'; hg.fillRect(0, 0, W, H);
  for (let i = 0; i < 120; i++) {
    const r = Math.sqrt(rnd()) * 210, a = rnd() * Math.PI * 2;
    const x = W / 2 + Math.cos(a) * r, y = H / 2 + Math.sin(a) * r;
    const L = rr(24, 50) * (1 - r / 420), ang = a + rr(-0.6, 0.6) + Math.PI / 2, len = rr(34, 56), wid = len * rr(0.38, 0.5);
    const col = new THREE.Color().setHSL(hue + rr(-0.03, 0.03), rr(0.45, 0.65), L / 100 + 0.1);
    for (const [gg, fill] of [[g, `rgb(${col.r * 255 | 0},${col.g * 255 | 0},${col.b * 255 | 0})`], [hg, `rgb(${(255 - r * 0.6) | 0},0,0)`]]) {
      gg.save(); gg.translate(x, y); gg.rotate(ang); gg.fillStyle = fill;
      gg.beginPath(); gg.moveTo(0, -len / 2); gg.quadraticCurveTo(wid, 0, 0, len / 2); gg.quadraticCurveTo(-wid, 0, 0, -len / 2); gg.fill();
      if (gg === g) { gg.strokeStyle = 'rgba(255,255,220,0.25)'; gg.lineWidth = 1.5; gg.beginPath(); gg.moveTo(0, -len / 2 + 3); gg.lineTo(0, len / 2 - 3); gg.stroke(); }
      gg.restore();
    }
  }
  const t = toTex(c, { wrap: false }); return { map: t, normalMap: heightToNormal(hc, 1.5) };
});

// ---------------- sunflower seed head (fibonacci spiral)
export const seedHead = () => once('seed', () => {
  const W = 512, H = 512;
  return texSet(W, H, (g) => {
    const gr = g.createRadialGradient(W / 2, H / 2, 0, W / 2, H / 2, W / 2); gr.addColorStop(0, '#3a2410'); gr.addColorStop(0.75, '#5a3615'); gr.addColorStop(0.92, '#8a5a1c'); gr.addColorStop(1, '#6b8a2a');
    g.fillStyle = gr; g.fillRect(0, 0, W, H);
    const N = 900, ga = Math.PI * (3 - Math.sqrt(5));
    for (let i = 0; i < N; i++) {
      const r = Math.sqrt(i / N) * W * 0.46, a = i * ga; const x = W / 2 + Math.cos(a) * r, y = H / 2 + Math.sin(a) * r;
      g.fillStyle = r < W * 0.12 ? `hsl(${rr(60, 80)},45%,${rr(28, 38)}%)` : `hsl(${rr(22, 32)},${rr(45, 60)}%,${rr(10, 22)}%)`;
      g.beginPath(); g.ellipse(x, y, 5.5, 4, a, 0, 7); g.fill();
      if (r > W * 0.38 && rnd() < 0.5) { g.fillStyle = 'rgba(255,200,60,0.7)'; g.beginPath(); g.arc(x, y, 2, 0, 7); g.fill(); }
    }
  }, (g) => {
    g.fillStyle = '#202020'; g.fillRect(0, 0, W, H);
    const N = 900, ga = Math.PI * (3 - Math.sqrt(5));
    for (let i = 0; i < N; i++) { const r = Math.sqrt(i / N) * W * 0.46, a = i * ga; g.fillStyle = '#e0e0e0'; g.beginPath(); g.ellipse(W / 2 + Math.cos(a) * r, H / 2 + Math.sin(a) * r, 5, 3.6, a, 0, 7); g.fill(); }
  }, { strength: 3 });
});

// ---------------- water ripple normal map
export const waterNormals = () => once('water', () => {
  const W = 512, H = 512; const hc = canvas(W, H); const hg = hc.getContext('2d');
  pixels(hg, W, H, (x, y) => { const v = (fbm(x / 64, y / 22, 5, 8, 5) * 0.75 + noise2(x / 6, y / 3, 85, 6) * 0.25) * 255; return [v, v, v]; });
  const t = heightToNormal(hc, 6); return t;
});

// ---------------- burlap weave
export const burlap = () => once('burlap', () => texSet(512, 512, (g, W, H) => {
  pixels(g, W, H, (x, y) => {
    const wx = Math.sin(x * Math.PI / 4) * 0.5 + 0.5, wy = Math.sin(y * Math.PI / 4) * 0.5 + 0.5;
    const over = ((Math.floor(x / 8) + Math.floor(y / 8)) % 2) ? wx : wy;
    const n = fbm(x / 50, y / 50, 4, 10, 12); const fib = noise2(x / 1.2, y / 6, 427, 9);
    const v = 150 + over * 50 + (n - 0.5) * 60 + fib * 20; return [v * 1.0, v * 0.82, v * 0.56];
  });
}, (g, W, H) => { pixels(g, W, H, (x, y) => { const wx = Math.sin(x * Math.PI / 4) * 0.5 + 0.5, wy = Math.sin(y * Math.PI / 4) * 0.5 + 0.5; const over = ((Math.floor(x / 8) + Math.floor(y / 8)) % 2) ? wx : wy; const v = over * 220; return [v, v, v]; }); }, { repeat: [3, 3], strength: 2.2 }));

// ---------------- painted enamel with fine scuffs (safe / register)
export const enamel = () => once('enamel', () => {
  const W = 512, H = 512; const c = canvas(W, H); const g = c.getContext('2d');
  pixels(g, W, H, (x, y) => { const n = fbm(x / 60, y / 60, 4, 8, 4); const s = noise2(x / 3, y / 3, 171, 8) > 0.985 ? 25 : 0; const v = 228 + n * 27 - s; return [v, v, v]; });
  const rc = canvas(W, H), rg = rc.getContext('2d');
  pixels(rg, W, H, (x, y) => { const n = fbm(x / 30, y / 30, 4, 17, 6); const v = 80 + n * 90; return [v, v, v]; });
  return { map: toTex(c), roughnessMap: toTex(rc, { srgb: false }) };
});

// ---------------- banknote (original design)
export const bill = () => once('bill', () => {
  const W = 512, H = 240; const c = canvas(W, H); const g = c.getContext('2d');
  g.fillStyle = '#cfe8c0'; g.fillRect(0, 0, W, H);
  for (let i = 0; i < 60; i++) { g.strokeStyle = `rgba(40,110,60,${rr(0.05, 0.15)})`; g.lineWidth = 1; g.beginPath(); g.ellipse(W / 2, H / 2, 40 + i * 4, 20 + i * 2, 0, 0, 7); g.stroke(); }
  g.strokeStyle = '#2f7a4a'; g.lineWidth = 10; g.strokeRect(8, 8, W - 16, H - 16); g.lineWidth = 2; g.strokeRect(22, 22, W - 44, H - 44);
  g.fillStyle = '#e9f5e0'; g.beginPath(); g.ellipse(W / 2, H / 2, 62, 76, 0, 0, 7); g.fill(); g.strokeStyle = '#2f7a4a'; g.lineWidth = 4; g.stroke();
  // pig portrait silhouette
  g.fillStyle = '#3d8a58'; g.beginPath(); g.arc(W / 2, H / 2 + 6, 38, 0, 7); g.fill();
  g.beginPath(); g.moveTo(W / 2 - 30, H / 2 - 22); g.lineTo(W / 2 - 18, H / 2 - 48); g.lineTo(W / 2 - 8, H / 2 - 30); g.fill();
  g.beginPath(); g.moveTo(W / 2 + 30, H / 2 - 22); g.lineTo(W / 2 + 18, H / 2 - 48); g.lineTo(W / 2 + 8, H / 2 - 30); g.fill();
  g.fillStyle = '#e9f5e0'; g.beginPath(); g.ellipse(W / 2, H / 2 + 14, 15, 11, 0, 0, 7); g.fill();
  g.fillStyle = '#2f7a4a'; g.font = 'bold 54px Georgia, serif'; g.textAlign = 'center';
  g.fillText('100', 82, 82); g.fillText('100', W - 82, H - 40);
  g.font = 'bold 22px Georgia, serif'; g.fillText('STEAL ESTATE', W - 112, 62); g.fillText('BANK NOTE', 112, H - 46);
  return toTex(c, { wrap: false });
});

// ---------------- the deed card
export const deed = (street = 'GOLD BAR BLVD', col = '#ffc733') => once('deed' + street, () => {
  const W = 360, H = 500; const c = canvas(W, H); const g = c.getContext('2d');
  g.fillStyle = '#fffbf0'; g.beginPath(); g.roundRect(0, 0, W, H, 30); g.fill();
  g.strokeStyle = '#14213d'; g.lineWidth = 10; g.beginPath(); g.roundRect(5, 5, W - 10, H - 10, 26); g.stroke();
  g.fillStyle = col; g.beginPath(); g.roundRect(5, 5, W - 10, 110, [26, 26, 0, 0]); g.fill(); g.stroke();
  g.fillStyle = '#14213d'; g.font = 'bold 30px sans-serif'; g.textAlign = 'center'; g.fillText('TITLE DEED', W / 2, 52); g.font = 'bold 34px sans-serif'; g.fillText(street, W / 2, 95);
  g.fillStyle = '#14213d'; g.beginPath(); g.moveTo(W / 2 - 70, 240); g.lineTo(W / 2, 165); g.lineTo(W / 2 + 70, 240); g.fill();
  g.fillStyle = '#ff4d3d'; g.beginPath(); g.moveTo(W / 2 - 56, 236); g.lineTo(W / 2, 178); g.lineTo(W / 2 + 56, 236); g.fill();
  g.fillStyle = '#ffd35e'; g.fillRect(W / 2 - 50, 236, 100, 70); g.fillStyle = '#14213d'; g.fillRect(W / 2 - 14, 262, 28, 44);
  g.font = '600 24px sans-serif'; g.fillStyle = '#14213d';
  [['RENT', '$4K'], ['WITH STREET', '$10K'], ['VALUE', 'HIGH']].forEach(([a, b], i) => { g.textAlign = 'left'; g.fillText(a, 40, 360 + i * 40); g.textAlign = 'right'; g.fillText(b, W - 40, 360 + i * 40); });
  return toTex(c, { wrap: false });
});

// ---------------- iris / eye ball (equirect, iris centred at u=0.25 which faces +Z)
export const eyeTex = (iris = '#5b3a1c') => once('eye' + iris, () => {
  const W = 512, H = 256; const c = canvas(W, H); const g = c.getContext('2d');
  g.fillStyle = '#fbfbf7'; g.fillRect(0, 0, W, H);
  const cx = W * 0.25, cy = H / 2, R = 46;
  const gr = g.createRadialGradient(cx, cy, 0, cx, cy, R); gr.addColorStop(0, iris); gr.addColorStop(0.7, iris); gr.addColorStop(1, '#111');
  g.fillStyle = gr; g.beginPath(); g.arc(cx, cy, R, 0, 7); g.fill();
  for (let i = 0; i < 40; i++) { const a = i / 40 * Math.PI * 2; g.strokeStyle = 'rgba(255,255,255,0.18)'; g.lineWidth = 1.5; g.beginPath(); g.moveTo(cx + Math.cos(a) * 16, cy + Math.sin(a) * 16); g.lineTo(cx + Math.cos(a) * 40, cy + Math.sin(a) * 40); g.stroke(); }
  g.fillStyle = '#05060a'; g.beginPath(); g.arc(cx, cy, 22, 0, 7); g.fill();
  g.fillStyle = '#ffffff'; g.beginPath(); g.ellipse(cx - 14, cy - 15, 10, 8, -0.5, 0, 7); g.fill(); g.beginPath(); g.arc(cx + 13, cy + 12, 4, 0, 7); g.fill();
  return toTex(c, { wrap: false });
});

// ---------------- safe dial (numbers ring)
export const dialTex = () => once('dial', () => {
  const S = 512; const c = canvas(S, S); const g = c.getContext('2d');
  const gr = g.createRadialGradient(S / 2, S / 2, 0, S / 2, S / 2, S / 2); gr.addColorStop(0, '#f4f1ea'); gr.addColorStop(1, '#cfcac0');
  g.fillStyle = gr; g.fillRect(0, 0, S, S);
  g.translate(S / 2, S / 2); g.fillStyle = '#1b1b1b'; g.font = 'bold 30px sans-serif'; g.textAlign = 'center';
  for (let i = 0; i < 100; i++) {
    const a = i / 100 * Math.PI * 2; g.save(); g.rotate(a);
    g.fillRect(-1.5, -S / 2 + 8, 3, i % 5 ? 16 : 30);
    if (i % 10 === 0) g.fillText(String(i), 0, -S / 2 + 70);
    g.restore();
  }
  g.fillStyle = '#c9a43a'; g.beginPath(); g.arc(0, 0, 110, 0, 7); g.fill(); g.fillStyle = '#8a6b1c'; g.beginPath(); g.arc(0, 0, 100, 0, 7); g.fill();
  g.fillStyle = '#e6c766'; g.beginPath(); g.arc(-20, -20, 70, 0, 7); g.fill();
  return toTex(c, { wrap: false });
});

// gold pinstripe door panel with name, for the safe
export const safeDoor = (bg = '#ffffff') => once('safedoor' + bg, () => {
  const W = 512, H = 600; const c = canvas(W, H); const g = c.getContext('2d');
  g.fillStyle = bg; g.fillRect(0, 0, W, H);
  g.strokeStyle = '#d9b44a'; g.lineWidth = 6; g.beginPath(); g.roundRect(26, 26, W - 52, H - 52, 30); g.stroke();
  g.lineWidth = 2.5; g.beginPath(); g.roundRect(42, 42, W - 84, H - 84, 22); g.stroke();
  for (const [x, y] of [[60, 60], [W - 60, 60], [60, H - 60], [W - 60, H - 60]]) { g.beginPath(); g.arc(x, y, 14, 0, 7); g.stroke(); g.beginPath(); g.arc(x, y, 5, 0, 7); g.fillStyle = '#d9b44a'; g.fill(); }
  g.fillStyle = '#d9b44a'; g.font = 'italic bold 52px Georgia, serif'; g.textAlign = 'center'; g.fillText('Vaultie', W / 2, H - 90);
  g.font = 'bold 20px Georgia, serif'; g.fillText('& CO. · EST. 1898', W / 2, H - 60);
  return toTex(c, { wrap: false });
});

// register keys and display
export const keyTex = (label) => once('key' + label, () => {
  const S = 128; const c = canvas(S, S); const g = c.getContext('2d');
  g.fillStyle = '#fffaf0'; g.fillRect(0, 0, S, S); g.strokeStyle = '#c9a43a'; g.lineWidth = 10; g.beginPath(); g.arc(S / 2, S / 2, S / 2 - 6, 0, 7); g.stroke();
  g.fillStyle = '#1b1b1b'; g.font = `bold ${label.length > 1 ? 44 : 60}px Georgia, serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(label, S / 2, S / 2 + 4);
  return toTex(c, { wrap: false });
});
export const ornate = (text, fg = '#d9b44a', bg = '#7a1414', w = 512, h = 160) => once('orn' + text + bg, () => {
  const c = canvas(w, h); const g = c.getContext('2d');
  g.fillStyle = bg; g.fillRect(0, 0, w, h);
  g.strokeStyle = fg; g.lineWidth = 6; g.strokeRect(10, 10, w - 20, h - 20); g.lineWidth = 2; g.strokeRect(20, 20, w - 40, h - 40);
  g.fillStyle = fg; g.font = `bold ${h * 0.5}px Georgia, serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, w / 2, h / 2 + 4);
  return toTex(c, { wrap: false });
});

// clock face
export const clockFace = () => once('clock', () => {
  const S = 512; const c = canvas(S, S); const g = c.getContext('2d');
  g.fillStyle = '#fbf6ea'; g.beginPath(); g.arc(S / 2, S / 2, S / 2, 0, 7); g.fill();
  g.translate(S / 2, S / 2); g.fillStyle = '#1c2540'; g.font = 'bold 54px Georgia, serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
  const R = ['XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'];
  for (let i = 0; i < 12; i++) { const a = i / 12 * Math.PI * 2; g.save(); g.rotate(a); g.fillText(R[i], 0, -S / 2 + 62); g.restore(); }
  for (let i = 0; i < 60; i++) { g.save(); g.rotate(i / 60 * Math.PI * 2); g.fillRect(-2, -S / 2 + 10, 4, i % 5 ? 12 : 22); g.restore(); }
  g.strokeStyle = '#c9a43a'; g.lineWidth = 3; g.beginPath(); g.arc(0, 0, S / 2 - 105, 0, 7); g.stroke();
  return toTex(c, { wrap: false });
});

// shop sign (hanging, two-sided)
export const shopSign = (text, sub, bg = '#14213d', fg = '#ffc733') => once('sign' + text, () => {
  const W = 512, H = 300; const c = canvas(W, H); const g = c.getContext('2d');
  g.fillStyle = bg; g.beginPath(); g.roundRect(0, 0, W, H, 40); g.fill();
  g.strokeStyle = fg; g.lineWidth = 8; g.beginPath(); g.roundRect(18, 18, W - 36, H - 36, 28); g.stroke();
  g.fillStyle = fg; g.textAlign = 'center'; g.font = 'bold 70px Georgia, serif'; g.fillText(text, W / 2, 140);
  g.font = 'italic 34px Georgia, serif'; g.fillText(sub, W / 2, 210);
  return toTex(c, { wrap: false });
});

// street name plate
export const plate = (text, col) => once('plate' + text, () => {
  const W = 512, H = 128; const c = canvas(W, H); const g = c.getContext('2d');
  g.fillStyle = '#fffbf0'; g.beginPath(); g.roundRect(0, 0, W, H, 24); g.fill();
  g.strokeStyle = col; g.lineWidth = 14; g.beginPath(); g.roundRect(7, 7, W - 14, H - 14, 20); g.stroke();
  g.fillStyle = '#14213d'; g.font = 'bold 60px sans-serif'; g.textAlign = 'center'; g.fillText(text, W / 2, 86);
  return toTex(c, { wrap: false });
});

// striped awning with scalloped valance (alpha)
export const awning = (a, b) => once('awn' + a + b, () => {
  const W = 512, H = 512; const c = canvas(W, H); const g = c.getContext('2d');
  const n = 8;
  for (let i = 0; i < n; i++) { g.fillStyle = i % 2 ? b : a; g.fillRect(i * W / n, 0, W / n, H * 0.82); }
  for (let i = 0; i < n; i++) { g.fillStyle = i % 2 ? b : a; g.beginPath(); g.arc((i + 0.5) * W / n, H * 0.82, W / n / 2, 0, Math.PI); g.fill(); }
  pixels2(g, W, H, (x, y, cc) => { const v = noise2(x / 1.5, y / 1.5, 341, 2) * 22 - 11 + (Math.sin(y * 0.8) * 4); return [cc[0] + v, cc[1] + v, cc[2] + v, cc[3]]; });
  return toTex(c, { wrap: false });
});

// louvred shutter
export const shutter = () => once('shutter', () => texSet(128, 256, (g, W, H) => {
  g.fillStyle = '#ffffff'; g.fillRect(0, 0, W, H);
  for (let y = 12; y < H - 12; y += 9) { const gr = g.createLinearGradient(0, y, 0, y + 9); gr.addColorStop(0, '#ffffff'); gr.addColorStop(1, '#9a9a9a'); g.fillStyle = gr; g.fillRect(12, y, W - 24, 9); }
  g.fillStyle = '#e8e8e8'; g.fillRect(0, 0, W, 12); g.fillRect(0, H - 12, W, 12); g.fillRect(0, 0, 12, H); g.fillRect(W - 12, 0, 12, H); g.fillRect(0, H / 2 - 5, W, 10);
}, (g, W, H) => {
  g.fillStyle = '#c0c0c0'; g.fillRect(0, 0, W, H);
  for (let y = 12; y < H - 12; y += 9) { const gr = g.createLinearGradient(0, y, 0, y + 9); gr.addColorStop(0, '#f0f0f0'); gr.addColorStop(1, '#303030'); g.fillStyle = gr; g.fillRect(12, y, W - 24, 9); }
  g.fillStyle = '#d8d8d8'; g.fillRect(0, H / 2 - 5, W, 10);
}, { strength: 4 }));

// paneled door
export const doorTex = () => once('door', () => texSet(256, 512, (g, W, H) => {
  g.fillStyle = '#ffffff'; g.fillRect(0, 0, W, H);
  for (const [x, y, w, h] of [[28, 210, 86, 120], [142, 210, 86, 120], [28, 360, 86, 120], [142, 360, 86, 120]]) {
    g.fillStyle = '#d8d8d8'; g.fillRect(x, y, w, h); g.fillStyle = '#ececec'; g.fillRect(x + 10, y + 10, w - 20, h - 20);
  }
  g.fillStyle = '#5a8aa8'; g.fillRect(28, 28, 200, 160); g.fillStyle = '#ffffff'; g.fillRect(124, 28, 8, 160); g.fillRect(28, 104, 200, 8);
}, (g, W, H) => {
  g.fillStyle = '#b0b0b0'; g.fillRect(0, 0, W, H);
  for (const [x, y, w, h] of [[28, 210, 86, 120], [142, 210, 86, 120], [28, 360, 86, 120], [142, 360, 86, 120]]) { g.fillStyle = '#606060'; g.fillRect(x, y, w, h); g.fillStyle = '#d0d0d0'; g.fillRect(x + 10, y + 10, w - 20, h - 20); }
  g.fillStyle = '#505050'; g.fillRect(28, 28, 200, 160);
}, { strength: 3 }));

// terracotta roof tile detail
export const tile = () => once('tile', () => texSet(128, 128, (g, W, H) => {
  pixels(g, W, H, (x, y) => { const n = fbm(x / 16, y / 16, 4, 8, 3); const v = 200 + (n - 0.5) * 80; const moss = Math.max(0, fbm(x / 30, y / 30, 3, 4, 9) - 0.6) * 2; return [v - moss * 80, v - moss * 20, v - moss * 90]; });
}, (g, W, H) => { pixels(g, W, H, (x, y) => { const v = fbm(x / 8, y / 8, 4, 16, 3) * 255; return [v, v, v]; }); }, { strength: 2 }));

// ================= round 2 additions =================
// fine cloth weave (normal only) for masks, capes, awnings
export const fabric = () => once('fabric', () => {
  const W = 256, H = 256; const hc = canvas(W, H); const g = hc.getContext('2d');
  pixels(g, W, H, (x, y) => { const a = Math.sin(x * Math.PI / 2) * 0.5 + 0.5, b = Math.sin(y * Math.PI / 2) * 0.5 + 0.5; const o = ((x >> 1) + (y >> 1)) % 2 ? a : b; const v = o * 180 + noise2(x / 3, y / 3, 85, 2) * 60; return [v, v, v]; });
  return heightToNormal(hc, 1.6, [6, 6]);
});
// enamel with chipped paint (chips show dark metal) + edge wear
export const enamelChipped = () => once('enamelC', () => {
  const W = 1024, H = 1024; const c = canvas(W, H); const g = c.getContext('2d');
  pixels(g, W, H, (x, y) => { const n = fbm(x / 90, y / 90, 4, 11, 4); const v = 228 + n * 27; return [v, v, v]; });
  for (let i = 0; i < 70; i++) {
    const edge = rnd() < 0.7; const x = edge ? (rnd() < 0.5 ? rr(0, 60) : rr(W - 60, W)) : rr(0, W), y = edge && rnd() < 0.5 ? (rnd() < 0.5 ? rr(0, 60) : rr(H - 60, H)) : rr(0, H);
    const r = rr(3, edge ? 14 : 7); g.fillStyle = `rgba(${rr(70, 100)},${rr(72, 100)},${rr(80, 110)},0.95)`; g.beginPath();
    for (let k = 0; k < 9; k++) { const a = k / 9 * Math.PI * 2, rr_ = r * rr(0.5, 1.3); k ? g.lineTo(x + Math.cos(a) * rr_, y + Math.sin(a) * rr_) : g.moveTo(x + Math.cos(a) * rr_, y + Math.sin(a) * rr_); }
    g.fill(); g.strokeStyle = 'rgba(255,255,255,0.35)'; g.lineWidth = 1; g.stroke();
  }
  for (let i = 0; i < 30; i++) { g.strokeStyle = `rgba(90,90,100,${rr(0.15, 0.35)})`; g.lineWidth = rr(0.6, 1.4); const x = rr(0, W), y = rr(0, H); g.beginPath(); g.moveTo(x, y); g.lineTo(x + rr(-40, 40), y + rr(-12, 12)); g.stroke(); }
  const rc = canvas(256, 256), rg = rc.getContext('2d'); pixels(rg, 256, 256, (x, y) => { const v = 80 + fbm(x / 30, y / 30, 4, 9, 6) * 90; return [v, v, v]; });
  return { map: toTex(c), roughnessMap: toTex(rc, { srgb: false }) };
});
// packed earth with moss between cobbles
export const mossDirt = () => once('mossdirt', () => texSet(512, 512, (g, W, H) => {
  pixels(g, W, H, (x, y) => { const n = fbm(x / 40, y / 40, 5, 13, 9); const f = noise2(x / 2, y / 2, 256, 3); const m = clamp((fbm(x / 60 + 9, y / 60, 4, 9, 19) - 0.45) * 3.5);
    const v = 80 + n * 55 + f * 25; const d = [v * 1.05, v * 0.93, v * 0.78]; const mo = [60 + f * 40, 95 + f * 50, 40 + f * 20]; return d.map((c, i) => c + (mo[i] - c) * m * 0.85); });
}, (g, W, H) => { pixels(g, W, H, (x, y) => { const v = noise2(x / 2, y / 2, 256, 3) * 200 + fbm(x / 30, y / 30, 3, 17, 9) * 55; return [v, v, v]; }); }, { strength: 3 }));
// sunflower leaf with veins
export const sunLeaf = () => once('sunleaf', () => texSet(256, 256, (g, W, H) => {
  pixels(g, W, H, (x, y) => { const u = x / W - 0.5, v = y / H; const n = fbm(x / 20, y / 20, 3, 13, 4); const vein = Math.abs(u) < 0.012 ? 1 : 0;
    const side = Math.abs(Math.sin((v * 7 + Math.abs(u) * 6) * Math.PI)) < 0.06 && Math.abs(u) < 0.42 ? 0.7 : 0;
    const c = new THREE.Color().setHSL(0.27 + n * 0.03, 0.55, 0.3 + n * 0.12 + (vein + side) * 0.12); return [c.r * 255, c.g * 255, c.b * 255]; });
}, (g, W, H) => { pixels(g, W, H, (x, y) => { const u = x / W - 0.5, v = y / H; const vein = Math.abs(u) < 0.014 ? 60 : 0; const side = Math.abs(Math.sin((v * 7 + Math.abs(u) * 6) * Math.PI)) < 0.07 && Math.abs(u) < 0.42 ? 50 : 0; const b = 150 - vein - side + fbm(x / 8, y / 8, 3, 32, 2) * 40; return [b, b, b]; }); }, { strength: 2.5 }));
// WANTED poster
export const poster = (kind = 0) => once('poster' + kind, () => {
  const W = 300, H = 420; const c = canvas(W, H); const g = c.getContext('2d');
  pixels(g, W, H, (x, y) => { const n = fbm(x / 30, y / 30, 4, 10, kind + 3); const e = Math.min(x, y, W - x, H - y); const burn = clamp(1 - e / 40) * 60; const v = 236 - n * 40 - burn; return [v, v * 0.93, v * 0.78]; });
  g.fillStyle = '#4a2a14'; g.textAlign = 'center';
  if (kind === 2) { g.font = 'bold 54px Georgia, serif'; g.fillText('VAULT', W / 2, 90); g.fillText('RUSH', W / 2, 150); g.font = 'italic 30px Georgia, serif'; g.fillText('tonight · 9 PM', W / 2, 200); g.fillStyle = '#c0392b'; g.beginPath(); g.arc(W / 2, 290, 60, 0, 7); g.fill(); g.fillStyle = '#f4d58a'; g.font = 'bold 70px Georgia, serif'; g.fillText('$', W / 2, 315); return toTex(c, { wrap: false }); }
  g.font = 'bold 66px Georgia, serif'; g.fillText('WANTED', W / 2, 78);
  g.strokeStyle = '#4a2a14'; g.lineWidth = 4; g.strokeRect(50, 100, W - 100, 170);
  g.fillStyle = '#d9b08a'; g.fillRect(52, 102, W - 104, 166);
  g.fillStyle = '#4a2a14';
  if (kind === 0) { g.beginPath(); g.arc(W / 2, 195, 58, 0, 7); g.fill(); g.beginPath(); g.moveTo(W / 2 - 50, 160); g.lineTo(W / 2 - 34, 120); g.lineTo(W / 2 - 18, 150); g.fill(); g.beginPath(); g.moveTo(W / 2 + 50, 160); g.lineTo(W / 2 + 34, 120); g.lineTo(W / 2 + 18, 150); g.fill(); g.fillStyle = '#d9b08a'; g.beginPath(); g.ellipse(W / 2, 210, 22, 16, 0, 0, 7); g.fill(); g.fillRect(W / 2 - 50, 178, 100, 10); }
  else { g.fillRect(W / 2 - 55, 135, 110, 120); g.fillStyle = '#d9b08a'; g.beginPath(); g.arc(W / 2, 205, 30, 0, 7); g.fill(); g.fillRect(W / 2 - 50, 160, 100, 12); }
  g.fillStyle = '#4a2a14'; g.font = 'bold 26px Georgia, serif'; g.fillText(kind === 0 ? 'THE PIGGY BANDIT' : 'THE SAFE CRACKER', W / 2, 310);
  g.font = 'italic 24px Georgia, serif'; g.fillText('for stealing deeds', W / 2, 345); g.font = 'bold 40px Georgia, serif'; g.fillText('$10K REWARD', W / 2, 395);
  return toTex(c, { wrap: false });
});
