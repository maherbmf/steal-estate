// The town around the houses: soft, pale, chunky. Fronts face +Z, feet at 0.
import * as THREE from 'three';
import { Kit, V, rr, pick, rnd, setSeed, roundRect, setTone } from './kit.mjs';

const CREAM = 0xfff3df, STONE = 0xe9dcc8, SLATE = 0x8fa0b8, WOOD = 0xb98a5c, IRON = 0x3d4658;
const GREEN = 0x7fbf6a, GREEN2 = 0x62a85a;
// wall, roof, shutter, door
const PAINT = [
  [0xf7d9d0, 0xd98e7c, 0x8fb8c9, 0x5d8aa8], [0xf9e7b8, 0xc98b6a, 0x9cc4a0, 0x4f8f78], [0xcfe6dc, 0xcf8d78, 0xf0b27a, 0xd9785c],
  [0xd6dff2, 0x8e9cc4, 0xf2c48a, 0x7a6bb0], [0xe6d8f0, 0x9a86bd, 0xa7d0c4, 0x6f9c8c], [0xfbe0c2, 0xb9806a, 0x9fb7de, 0x5b78b5],
  [0xdcebc8, 0xc48a6a, 0xf4a8a0, 0xc96a6a], [0xf4d6e4, 0xb784a4, 0x9ccfd2, 0x4f95a0],
];
const FLOWERS = [0xff8fb0, 0xffd257, 0xffffff, 0xff9d5c, 0xb59cff];

// A low iron rail under a window.
function flowerBox(k, w, at) {
  k.slab('matte', w, 0.04, 0.04, IRON, V(at.x, at.y + 0.3, at.z + 0.1)); k.slab('matte', w, 0.04, 0.2, IRON, V(at.x, at.y, at.z));
  const n = Math.round(w / 0.13); for (let i = 0; i <= n; i++) k.slab('matte', 0.018, 0.3, 0.018, IRON, V(at.x - w / 2 + i * w / n, at.y + 0.15, at.z + 0.1));
}

function windowAt(k, x, y, w, h, shutter, opts = {}) {
  const z = 0.0;
  k.box('matte', w + 0.22, h + 0.22, 0.14, CREAM, V(x, y, z + 0.02), null, 0.05, 1);
  if (opts.arch) k.add('matte', new THREE.CylinderGeometry(w / 2 + 0.11, w / 2 + 0.11, 0.14, 20, 1, false, 0, Math.PI), CREAM, V(x, y + h / 2, z + 0.02), [Math.PI / 2, Math.PI / 2, 0]);
  k.slab('glow', w, h, 0.1, opts.lit ? 0xffc873 : 0x4f5f8c, V(x, y, z + 0.06));
  k.slab('matte', 0.05, h, 0.12, CREAM, V(x, y, z + 0.07)); k.slab('matte', w, 0.05, 0.12, CREAM, V(x, y + h * 0.12, z + 0.07));
  k.box('matte', w + 0.36, 0.12, 0.28, STONE, V(x, y - h / 2 - 0.12, z + 0.08), null, 0.04, 1);
  if (shutter) for (const s of [-1, 1]) { k.box('matte', w * 0.48, h + 0.06, 0.1, shutter, V(x + s * (w * 0.76 + 0.1), y, z + 0.06), null, 0.03, 1); for (const q of [-0.28, 0, 0.28]) k.slab('matte', w * 0.34, 0.05, 0.03, CREAM, V(x + s * (w * 0.76 + 0.1), y + q * h, z + 0.12)); }
}

// One town house, 5 wide and 5 deep. style 0..7 picks the paint; `shop` gives an awning and a display window.
export function townHouse(index) {
  setSeed(100 + index * 13); setTone('town');
  const [wall, roof, shutter, doorColor] = PAINT[index % PAINT.length], k = new Kit('town_' + index);
  const W = 5, D = 5, G = 3.1, FH = 2.45, floors = 2 + (index % 3 === 1 ? 1 : 0), H = G + FH * floors - (index % 4 === 2 ? 0.3 : 0), F = D / 2;
  const shop = index % 2 === 0;
  k.slab(index % 3 === 2 ? 'matte' : 'brick', W - 0.02, H, D - 0.1, wall, V(0, H / 2, -0.05));
  k.slab('matte', W, 0.7, D, STONE, V(0, 0.35, 0.02));
  k.box('matte', W + 0.06, 0.2, D + 0.16, CREAM, V(0, G - 0.05, 0.02), null, 0.05, 1);
  // corner stones
  for (const x of [-1, 1]) for (let y = 0.95, i = 0; y < H - 0.3; y += 0.52, i++) k.box('matte', i % 2 ? 0.34 : 0.5, 0.46, 0.14, CREAM, V(x * (W / 2 - (i % 2 ? 0.17 : 0.25)), y, F - 0.06), null, 0.04, 1);
  k.box('matte', W + 0.2, 0.3, D + 0.36, CREAM, V(0, H + 0.1, 0.02), null, 0.08, 1);
  for (let i = 0; i < 9; i++) k.box('matte', 0.18, 0.22, 0.2, CREAM, V(-2.2 + i * 0.55, H - 0.12, F + 0.04), null, 0.04, 1);
  k.push(V(0, 0, F - 0.05));
  const dx = shop ? 1.55 : (index % 4 === 1 ? -1.4 : 0);
  // door
  k.box('matte', 1.3, 2.35, 0.2, CREAM, V(dx, 1.2, 0.02), null, 0.08, 1); k.box('gloss', 0.98, 2.1, 0.18, doorColor, V(dx, 1.06, 0.06), null, 0.08, 1);
  for (const [x, y] of [[-0.22, 1.5], [0.22, 1.5], [-0.22, 0.62], [0.22, 0.62]]) k.box('gloss', 0.32, 0.66, 0.06, new THREE.Color(doorColor).multiplyScalar(1.25).getHex(), V(dx + x, y, 0.15), null, 0.04, 1);
  k.ball('metal', 0.06, 0xffd66b, V(dx + 0.36, 1.02, 0.2), null, 8); k.box('matte', 1.5, 0.16, 0.6, STONE, V(dx, 0.08, 0.3), null, 0.05, 1);
  if (shop) {
    k.box('matte', 2.75, 1.85, 0.16, CREAM, V(-0.7, 1.5, 0.03), null, 0.08, 1); k.slab('glow', 2.5, 1.6, 0.1, 0xffe2a6, V(-0.7, 1.5, 0.08));
    for (const x of [-0.62, 0.62]) k.slab('matte', 0.07, 1.6, 0.12, CREAM, V(-0.7 + x, 1.5, 0.1));
    for (let i = 0; i < 12; i++) k.box('matte', 0.262, 0.07, 1.15, i % 2 ? CREAM : shutter, V(-2.14 + i * 0.262, 2.66, 0.55), [0.5, 0, 0], 0.02, 1);
    for (let i = 0; i < 12; i++) k.ball('matte', 0.131, i % 2 ? CREAM : shutter, V(-2.14 + i * 0.262, 2.37, 1.05), [1, 1, 0.28], 8);
    flowerBox(k, 2.4, V(-0.7, 0.5, 0.3));
  } else {
    for (const x of dx === 0 ? [-1.6, 1.6] : [0.3, 1.65]) { windowAt(k, x, 1.75, 0.8, 1.2, null, { arch: true, lit: rnd() > 0.4 }); flowerBox(k, 1.0, V(x, 0.86, 0.28)); }
    k.cone('matte', 0.85, 0.42, CREAM, V(dx, 2.55, 0.05), [0, Math.PI / 4, 0], 4, [1, 1, 0.5]);
  }
  for (let f = 0; f < floors; f++) {
    const y = G + FH * f + 1.28;
    for (const x of [-1.55, 0, 1.55]) {
      const balcony = f === 0 && x === 0 && index % 3 === 0;
      windowAt(k, x, y, 0.72, 1.3, shutter, { lit: rnd() > 0.55, arch: f === floors - 1 && index % 4 === 3 });
      if (balcony) { k.box('matte', 1.6, 0.14, 0.7, STONE, V(x, y - 0.9, 0.4), null, 0.05, 1); for (let i = 0; i < 7; i++) k.cyl('matte', 0.025, 0.025, 0.6, IRON, V(x - 0.72 + i * 0.24, y - 0.55, 0.72), null, 5); k.slab('matte', 1.6, 0.06, 0.06, IRON, V(x, y - 0.25, 0.72)); }
      else if ((f + Math.round(x)) % 2 === 0) flowerBox(k, 0.95, V(x, y - 0.88, 0.26), 6);
    }
  }
  k.pop();
  // the garden side: plainer, but not blank
  k.push(V(0, 0, -F - 0.02), [0, Math.PI, 0]);
  k.box('gloss', 0.95, 2.1, 0.12, doorColor, V(index % 2 ? 1.5 : -1.5, 1.05, 0.04), null, 0.06, 1); windowAt(k, index % 2 ? -0.8 : 0.8, 1.8, 0.8, 1.1, shutter, {});
  for (let f = 0; f < floors; f++) for (const x of [-1.3, 1.3]) { windowAt(k, x, G + FH * f + 1.28, 0.72, 1.25, null, { lit: rnd() > 0.6 }); if ((f + x) > 0 && rnd() > 0.4) flowerBox(k, 0.95, V(x, G + FH * f + 0.4, 0.26), 6); }
  k.cyl('matte', 0.07, 0.07, H, STONE, V(2.3, H / 2, 0.06), null, 8);
  k.pop();
  roofOn(k, index, W, D, H + 0.22, roof, wall);
  return k.shade(0.14);
}

function roofOn(k, index, W, D, y, roof, wall) {
  const F = D / 2, style = index % 4;
  if (style === 0 || style === 3) { // mansard with dormers
    const s = new THREE.Shape(); s.moveTo(-F - 0.2, 0); s.lineTo(F + 0.2, 0); s.lineTo(F - 0.75, 1.7); s.lineTo(-F + 0.75, 1.7); s.lineTo(-F - 0.2, 0);
    k.plate('matte', s, W + 0.02, roof, V(-W / 2 - 0.01, y, 0), [0, Math.PI / 2, 0], 0); k.box('matte', W + 0.1, 0.18, D - 1.2, CREAM, V(0, y + 1.75, 0), null, 0.05, 1);
    for (const x of [-1.2, 1.2]) { k.box('matte', 1.0, 1.25, 1.1, wall, V(x, y + 0.75, F - 0.45), null, 0.05, 1); k.push(V(x, y + 0.72, F + 0.1)); windowAt(k, 0, 0, 0.5, 0.7, null, { lit: x > 0 }); k.pop(); k.add('matte', new THREE.CylinderGeometry(0.62, 0.62, 1.3, 16, 1, false, 0, Math.PI), roof, V(x, y + 1.3, F - 0.4), [Math.PI / 2, Math.PI / 2, 0]); }
  } else if (style === 1) { // stepped front gable
    for (let i = 0; i < 5; i++) k.box('matte', W - i * 0.95, 0.55, 0.4, i % 2 ? CREAM : wall, V(0, y + 0.22 + i * 0.5, F - 0.15), null, 0.06, 1);
    k.box('matte', 0.5, 0.5, 0.5, CREAM, V(0, y + 2.75, F - 0.15), null, 0.1, 1); k.push(V(0, y + 1.0, F + 0.06)); windowAt(k, 0, 0, 0.6, 0.8, null, { lit: true, arch: true }); k.pop();
    const s = new THREE.Shape(); s.moveTo(-W / 2, 0); s.lineTo(W / 2, 0); s.lineTo(0, 2.2); s.lineTo(-W / 2, 0); k.plate('matte', s, D - 0.5, roof, V(0, y, -F), null, 0);
  } else { // pitched, ridge along the street
    const s = new THREE.Shape(); s.moveTo(-F - 0.3, -0.1); s.lineTo(F + 0.3, -0.1); s.lineTo(0, 2.2); s.lineTo(-F - 0.3, -0.1);
    k.plate('matte', s, W + 0.02, roof, V(-W / 2 - 0.01, y, 0), [0, Math.PI / 2, 0], 0);
    for (let r = 0; r < 5; r++) k.box('matte', W + 0.06, 0.09, 0.16, new THREE.Color(roof).multiplyScalar(0.88).getHex(), V(0, y + 0.1 + r * 0.42, F + 0.14 - r * 0.53), [0.7, 0, 0], 0.03, 1);
    k.box('matte', 1.1, 1.2, 1.2, wall, V(0, y + 0.85, F - 0.7), null, 0.05, 1); k.push(V(0, y + 0.85, F - 0.1)); windowAt(k, 0, 0, 0.55, 0.7, null, { lit: true }); k.pop(); k.add('matte', new THREE.ConeGeometry(0.95, 0.6, 4), roof, V(0, y + 1.72, F - 0.7), [0, Math.PI / 4, 0]);
  }
  const cx = index % 2 ? 1.6 : -1.5; k.box('matte', 0.7, 2.0, 0.6, 0xd9a58c, V(cx, y + 1.9, -0.9), null, 0.04, 1); k.box('matte', 0.86, 0.2, 0.76, CREAM, V(cx, y + 2.9, -0.9), null, 0.05, 1);
  for (const q of [-0.18, 0.18]) k.cyl('matte', 0.1, 0.13, 0.35, 0xc98263, V(cx + q, y + 3.1, -0.9), null, 8);
}

// The way through to the next garden: 3.4 wide and tall enough for two floors, not for three.
export function arch(index) {
  setSeed(300 + index); setTone('town'); const [wall, roof, shutter] = PAINT[(index * 3 + 1) % 8], k = new Kit('arch_' + index), D = 5, W = 3.5, H = 9.2;
  const s = new THREE.Shape(); s.moveTo(-W / 2, 0); s.lineTo(-1.5, 0); s.lineTo(-1.5, 4.2); s.absarc(0, 4.2, 1.5, Math.PI, 0, true); s.lineTo(1.5, 0); s.lineTo(W / 2, 0); s.lineTo(W / 2, H); s.lineTo(-W / 2, H); s.lineTo(-W / 2, 0);
  k.plate('matte', s, D - 0.2, wall, V(0, 0, -D / 2 + 0.1), null, 0);
  for (const z of [-1, 1]) {
    for (let i = 0; i <= 10; i++) { const a = Math.PI * i / 10; k.box('matte', 0.5, 0.42, 0.3, i === 5 ? 0xffd98a : CREAM, V(Math.cos(a) * 1.62, 4.2 + Math.sin(a) * 1.62, z * (D / 2 - 0.1)), [0, 0, a], 0.05, 1); }
    for (const x of [-1, 1]) for (let y = 0.3, i = 0; y < 4.1; y += 0.5, i++) k.box('matte', i % 2 ? 0.3 : 0.42, 0.44, 0.3, CREAM, V(x * 1.62, y, z * (D / 2 - 0.1)), null, 0.05, 1);
    k.push(V(0, 0, z * (D / 2 - 0.1)), [0, z > 0 ? 0 : Math.PI, 0]); windowAt(k, 0, 7.4, 0.75, 1.2, shutter, { lit: true }); flowerBox(k, 1.0, V(0, 6.55, 0.25)); k.pop();
  }
  k.box('matte', W + 0.1, 0.3, D + 0.4, CREAM, V(0, H + 0.1, 0), null, 0.08, 1);
  const r = new THREE.Shape(); r.moveTo(-D / 2 - 0.3, 0); r.lineTo(D / 2 + 0.3, 0); r.lineTo(0, 2); r.lineTo(-D / 2 - 0.3, 0); k.plate('matte', r, W + 0.1, roof, V(-W / 2 - 0.05, H + 0.2, 0), [0, Math.PI / 2, 0], 0);
  return k.shade(0.14);
}

// The clock tower stands on four legs over the middle of the Square; a house can hang inside.
export function clockTower() {
  setTone('town'); const k = new Kit('clock_tower'), roof = 0xd8705c, wall = 0xfbe9cf;
  for (const x of [-1, 1]) for (const z of [-1, 1]) { k.push(V(x * 3.9, 0, z * 3.9)); k.box('matte', 2.0, 0.9, 2.0, STONE, V(0, 0.45, 0), null, 0.12); k.box('matte', 1.6, 10, 1.6, wall, V(0, 5.4, 0), null, 0.1); for (let y = 1.2, i = 0; y < 10; y += 0.75, i++) for (const q of [-1, 1]) k.box('matte', i % 2 ? 0.4 : 0.6, 0.62, 1.72, CREAM, V(q * 0.62, y, 0), null, 0.06, 1); k.pop(); }
  for (let side = 0; side < 4; side++) {
    k.push(V(0, 0, 0), [0, side * Math.PI / 2, 0]);
    const s = new THREE.Shape(); s.moveTo(-3.2, 0); s.lineTo(-3.2, 3.2); s.lineTo(3.2, 3.2); s.lineTo(3.2, 0); s.absarc(0, 0, 3.2, 0, Math.PI, false);
    k.plate('matte', s, 1.0, wall, V(0, 8.0, 3.5), null, 0.04); for (let i = 0; i <= 12; i++) { const a = Math.PI * i / 12; k.box('matte', 0.62, 0.72, 1.3, i === 6 ? 0xffd98a : CREAM, V(Math.cos(a) * 3.1, 8.0 + Math.sin(a) * 3.1, 4.0), [0, 0, a], 0.06, 1); }
    k.box('matte', 10.2, 0.6, 1.6, CREAM, V(0, 11.5, 4.1), null, 0.12);
    k.box('matte', 7.4, 6.2, 0.6, wall, V(0, 14.9, 3.4), null, 0.1);
    // clock
    k.cyl('matte', 2.15, 2.15, 0.4, 0xd9a441, V(0, 15.2, 3.75), [Math.PI / 2, 0, 0], 40); k.cyl('glow', 1.9, 1.9, 0.46, 0xfff2cf, V(0, 15.2, 3.77), [Math.PI / 2, 0, 0], 40);
    for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283; k.box('matte', i % 3 ? 0.1 : 0.18, i % 3 ? 0.26 : 0.4, 0.08, 0x4a3a52, V(Math.sin(a) * 1.58, 15.2 + Math.cos(a) * 1.58, 4.02), [0, 0, -a], 0.03, 1); }
    k.box('matte', 8.6, 0.6, 1.0, CREAM, V(0, 18.2, 3.7), null, 0.12);
    for (const x of [-2.6, 0, 2.6]) k.box('matte', 0.7, 3.0, 0.7, wall, V(x, 20, 2.6), null, 0.1); k.box('matte', 6.6, 0.45, 0.9, CREAM, V(0, 21.6, 2.8), null, 0.1);
    k.pop();
  }
  k.cone('matte', 5.3, 6.2, roof, V(0, 24.8, 0), [0, Math.PI / 4, 0], 4); k.cone('matte', 5.5, 0.6, CREAM, V(0, 22.0, 0), [0, Math.PI / 4, 0], 4);
  k.ball('metal', 0.5, 0xffd66b, V(0, 28.1, 0)); k.cyl('metal', 0.07, 0.07, 1.6, 0xffd66b, V(0, 29, 0), null, 8);
  k.add('metal', new THREE.LatheGeometry([[0.05, 1.1], [0.5, 1.0], [0.75, 0.4], [1.0, 0], [0.9, 0]].map(([x, y]) => new THREE.Vector2(x, y)), 20), 0xe8b54a, V(0, 19.3, 0));
  k.shade(0.1);
  for (const [name, len, w] of [['hour', 1.0, 0.2], ['minute', 1.5, 0.13]]) { const h = k.child(name); h.box('matte', w, len, 0.1, 0x4a3a52, V(0, len / 2 - 0.15, 0), null, 0.05, 1); }
  return k;
}

export function props() {
  const out = [];
  const make = (name, seed, fn) => { setSeed(seed); setTone(name === 'mailbox' ? 'shop' : 'town'); const k = new Kit(name); fn(k); out.push(k.shade(0.12)); };
  make('lamp', 1, (k) => { k.cyl('matte', 0.14, 0.2, 0.4, IRON, V(0, 0.2, 0), null, 12); k.cyl('matte', 0.06, 0.08, 3.0, IRON, V(0, 1.8, 0), null, 10); k.ring('matte', 0.1, 0.035, IRON, V(0, 2.6, 0), [Math.PI / 2, 0, 0], 12); k.cyl('glow', 0.2, 0.15, 0.42, 0xffe6a8, V(0, 3.5, 0), null, 8); k.cone('matte', 0.3, 0.24, IRON, V(0, 3.83, 0), null, 8); k.ball('matte', 0.07, IRON, V(0, 3.98, 0), null, 8); });
  make('tree_round', 2, (k) => { k.cyl('matte', 0.13, 0.2, 1.7, 0x9a6f4c, V(0, 0.85, 0), null, 9); for (const [x, y, z, r] of [[0, 2.5, 0, 1.0], [0.55, 2.15, 0.25, 0.65], [-0.5, 2.2, -0.2, 0.7], [0.1, 2.2, 0.6, 0.6], [0, 3.2, -0.1, 0.65]]) k.add('leaf', new THREE.IcosahedronGeometry(r, 2), y > 2.4 ? 0x9ad07a : GREEN, V(x, y, z)); });
  make('vent', 3, (k) => { k.box('metal', 1.1, 0.5, 0.8, 0x9aa0ad, V(0, 0.25, 0), null, 0.04, 1); for (let i = 0; i < 6; i++) k.slab('matte', 0.9, 0.03, 0.04, IRON, V(0, 0.1 + i * 0.065, 0.4)); k.cyl('metal', 0.14, 0.14, 0.9, 0x9aa0ad, V(0.35, 0.8, -0.1), null, 12); k.cone('metal', 0.24, 0.2, 0x9aa0ad, V(0.35, 1.3, -0.1), null, 12); });
  make('tree_cone', 4, (k) => { k.cyl('matte', 0.35, 0.28, 0.5, 0xd98f6a, V(0, 0.25, 0), null, 14); for (const [y, r, h] of [[1.2, 0.75, 1.3], [1.9, 0.55, 1.1], [2.5, 0.36, 0.9]]) k.cone('leaf', r, h, y > 1.5 ? 0x8fcf8a : 0x6db573, V(0, y, 0), null, 14); });
  make('bush', 5, (k) => { for (let i = 0; i < 7; i++) k.add('leaf', new THREE.IcosahedronGeometry(rr(0.3, 0.5), 1), i % 2 ? GREEN : GREEN2, V(rr(-0.5, 0.5), 0.3, rr(-0.35, 0.35))); });
  make('planter', 6, (k) => { k.box('matte', 2.2, 0.5, 0.7, STONE, V(0, 0.25, 0), null, 0.04, 1); k.box('leaf', 2.0, 0.5, 0.52, GREEN2, V(0, 0.68, 0), null, 0.08, 2); });
  make('bins', 7, (k) => { for (const x of [-0.4, 0.42]) { k.cyl('metal', 0.3, 0.26, 0.8, 0xa9b0bd, V(x, 0.4, 0), null, 16); for (const y of [0.2, 0.5]) k.ring('metal', 0.29, 0.02, 0xa9b0bd, V(x, y, 0), [Math.PI / 2, 0, 0], 16); k.cone('metal', 0.34, 0.14, 0xa9b0bd, V(x + (x > 0 ? 0.1 : 0), 0.87, 0), [0, 0, x > 0 ? -0.2 : 0], 16); } for (const [x, z, r] of [[0.95, 0.1, 0.26], [0.75, 0.4, 0.2]]) k.ball('gloss', r, 0x2b2b36, V(x, r * 0.8, z), [1, 0.9, 1], 10); });
  make('bench', 8, (k) => { for (const z of [0, 0.17, 0.34]) k.box('matte', 1.8, 0.07, 0.14, WOOD, V(0, 0.5, z), null, 0.03, 1); for (const y of [0.72, 0.9]) k.box('matte', 1.8, 0.13, 0.06, WOOD, V(0, y, -0.1), [-0.15, 0, 0], 0.03, 1); for (const x of [-0.75, 0.75]) { k.box('matte', 0.08, 0.5, 0.5, IRON, V(x, 0.25, 0.15), null, 0.03, 1); k.box('matte', 0.08, 0.55, 0.07, IRON, V(x, 0.75, -0.14), [-0.15, 0, 0], 0.03, 1); } });
  make('mailbox', 9, (k) => { k.cyl('gloss', 0.16, 0.22, 0.6, IRON, V(0, 0.3, 0), null, 14); k.box('gloss', 1.0, 0.95, 0.8, 0xf0483a, V(0, 1.05, 0), null, 0.1); k.add('gloss', new THREE.CylinderGeometry(0.5, 0.5, 0.8, 24, 1, false, 0, Math.PI), 0xf0483a, V(0, 1.5, 0), [Math.PI / 2, Math.PI / 2, 0]); k.box('gloss', 1.08, 0.1, 0.88, 0xfff3df, V(0, 1.5, 0), null, 0.04, 1); k.box('gloss', 0.66, 0.14, 0.1, INKY, V(0, 1.28, 0.4), null, 0.04, 1); k.plate('gloss', roundRect(0.5, 0.34, 0.04), 0.03, 0xfff3df, V(0, 0.92, 0.4), null, 0.01); k.ball('gloss', 0.07, 0xf0483a, V(0, 0.94, 0.46), null, 10); k.ball('gloss', 0.07, 0xffd23f, V(0, 2.06, 0), null, 10); });
  make('boat', 10, (k) => { const s = new THREE.Shape(); s.moveTo(-1.2, -0.45); s.quadraticCurveTo(0.6, -0.65, 1.5, 0); s.quadraticCurveTo(0.6, 0.65, -1.2, 0.45); s.lineTo(-1.2, -0.45); k.plate('gloss', s, 0.4, 0x6fb3d9, V(0, 0.4, 0), [Math.PI / 2, 0, 0], 0.06); k.plate('matte', s, 0.05, WOOD, V(0.02, 0.48, 0), [Math.PI / 2, 0, 0], 0); for (const x of [-0.7, 0.2]) k.box('matte', 0.25, 0.08, 1.0, CREAM, V(x, 0.55, 0), null, 0.03, 1); });
  make('cone', 11, (k) => { setTone('shop'); k.box('matte', 0.5, 0.05, 0.5, 0x2b2b36, V(0, 0.025, 0), null, 0.02, 1); k.cyl('matte', 0.05, 0.19, 0.62, 0xff6a1f, V(0, 0.35, 0), null, 14); setTone(null); k.cyl('matte', 0.095, 0.135, 0.15, 0xd8ccb4, V(0, 0.38, 0), null, 14); });
  make('crates', 12, (k) => { k.box('matte', 0.8, 0.6, 0.8, WOOD, V(0, 0.3, 0), null, 0.05, 1); for (const y of [0.15, 0.45]) k.box('matte', 0.86, 0.09, 0.86, 0xd2a878, V(0, y, 0), null, 0.02, 1); k.box('matte', 0.6, 0.5, 0.6, 0xd2a878, V(0.1, 0.85, 0.05), [0, 0.4, 0], 0.05, 1); k.cyl('matte', 0.3, 0.3, 0.75, 0xb07a50, V(-0.85, 0.38, 0.15), null, 14); for (const y of [0.2, 0.55]) k.ring('matte', 0.3, 0.03, IRON, V(-0.85, y, 0.15), [Math.PI / 2, 0, 0], 14); });
  make('hedge', 13, (k) => { k.box('leaf', 2.0, 1.5, 1.1, GREEN2, V(0, 0.75, 0), null, 0.3, 3); for (let i = 0; i < 9; i++) k.add('leaf', new THREE.IcosahedronGeometry(rr(0.28, 0.42), 1), i % 2 ? GREEN : 0x74b866, V(rr(-0.9, 0.9), rr(0.7, 1.5), rr(-0.4, 0.4))); });
  make('bollard', 14, (k) => { k.cyl('matte', 0.14, 0.17, 0.8, CREAM, V(0, 0.4, 0), null, 12); k.ball('metal', 0.15, 0xc99a4a, V(0, 0.86, 0), null, 12); });
  // Street gate: two posts and a board the game paints in the owner's colour.
  make('gate', 15, (k) => { for (const x of [-1, 1]) { k.push(V(x * 7.2, 0, 0)); k.box('matte', 0.9, 0.7, 0.9, STONE, V(0, 0.35, 0), null, 0.1); k.box('matte', 0.6, 5.4, 0.6, CREAM, V(0, 3.2, 0), null, 0.1); k.box('glow', 0.42, 0.6, 0.42, 0xffc873, V(0, 6.3, 0), null, 0.03, 1); k.cone('matte', 0.42, 0.3, IRON, V(0, 6.75, 0), [0, Math.PI / 4, 0], 4); for (const a of [-1, 1]) for (const b of [-1, 1]) k.slab('matte', 0.05, 0.62, 0.05, IRON, V(a * 0.21, 6.3, b * 0.21)); k.box('matte', 0.85, 0.25, 0.85, STONE, V(0, 5.85, 0), null, 0.08); k.pop(); } });
  make('lot', 16, (k) => { k.plate('matte', roundRect(4.2, 3.8, 0.5), 0.1, 0xdccbb0, V(0, 0.0, 0), [-Math.PI / 2, 0, 0], 0.05); });
  // The rest of the city: dark blocks with some lights on.
  make('skyline', 17, (k) => { for (let i = 0; i < 7; i++) { const w = rr(4, 7), h = rr(12, 30), x = -18 + i * 6 + rr(-1, 1), z = rr(-3, 3); k.slab('matte', w, h, 5, i % 2 ? 0x8f88a8 : 0x77708f, V(x, h / 2 - 2, z)); if (i % 3 === 0) { k.cone('matte', w * 0.7, 4, 0x77708f, V(x, h, z), [0, Math.PI / 4, 0], 4, [1, 1, 0.7]); } else if (i % 3 === 1) { k.cyl('matte', 1.1, 1.1, 2, 0x77708f, V(x, h - 0.5, z), null, 10); k.cone('matte', 1.3, 1, 0x77708f, V(x, h + 1, z), null, 10); }
    for (let a = 0; a < Math.floor(w / 1.3); a++) for (let y = 3; y < h - 4; y += 2) if (rnd() > 0.6) k.slab('glow', 0.55, 0.9, 0.06, rnd() > 0.3 ? 0xffc873 : 0xffe0ac, V(x - w / 2 + 0.9 + a * 1.3, y, z + 2.52)); } });
  return out;
}
const INKY = 0x14213d, WHITEY = 0xffffff;
