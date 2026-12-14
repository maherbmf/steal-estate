// The houses you can steal: one kind = one giant sign, one floor = one coin. Front faces +Z, feet at 0.
// Each file has the body and one child per mood: sleep, smug, scream, dizzy, happy.
import * as THREE from 'three';
import { Kit, V, rr, setSeed, setTone } from './kit.mjs';

const K = {
  donut: { wall: 0xff9ec4, trim: 0xfff4e6, roof: 0xc2497f, door: 0x8d3a63, a: 0xff5c9c },
  pizza: { wall: 0xff8438, trim: 0xfff4e6, roof: 0xbe3420, door: 0x7c2a1c, a: 0xe03c28 },
  fish: { wall: 0x55adf7, trim: 0xfff4e6, roof: 0x1f58a6, door: 0x1c4278, a: 0x2f7fe0 },
  cactus: { wall: 0x7bcf60, trim: 0xfff4e6, roof: 0x26763f, door: 0x245a38, a: 0x3fa35c },
};
const INK = 0x14213d, WHITE = 0xffffff, GOLD = 0xffd23f;
const W = 2.0, D = 1.7, FH = 1.12;

function sign(k, kind, y) {
  k.push(V(0, kind === 'fish' ? y - 0.22 : y, 0));
  if (kind === 'donut') {
    k.add('gloss', new THREE.TorusGeometry(0.62, 0.3, 16, 40), 0xe0a25e, V(0, 0.86, 0));
    const icing = new THREE.TorusGeometry(0.62, 0.318, 18, 54), p = icing.attributes.position;
    for (let i = 0; i < p.count; i++) { const a = Math.atan2(p.getY(i), p.getX(i)), z = 0.02 + 0.05 * Math.sin(a * 9); if (p.getZ(i) < z) p.setZ(i, z); }
    icing.computeVertexNormals(); k.add('gloss', icing, 0xf04a8c, V(0, 0.86, 0.03));
    // and on the back, so that it reads from both sides
    k.add('gloss', icing, 0xff5fa2, V(0, 0.86, -0.03), [0, Math.PI, 0]);
    const cols = [0xf3e2c0, 0xffd23f, 0x52d3c5, 0xf3e2c0];
    for (let i = 0; i < 52; i++) { const a = rr(0, 6.28), b = rr(0.5, 2.6), R = 0.62 + Math.cos(b) * 0.33, s = i % 2 ? 1 : -1; k.pill('gloss', 0.028, 0.1, cols[i % 4], V(Math.cos(a) * R, 0.86 + Math.sin(a) * R, s * (0.05 + Math.sin(b) * 0.33)), [0, 0, rr(0, 3)], 6); }
  } else if (kind === 'pizza') {
    const s = new THREE.Shape(); s.moveTo(0, -0.95); s.lineTo(0.72, 0.55); s.quadraticCurveTo(0, 0.85, -0.72, 0.55); s.lineTo(0, -0.95);
    k.plate('gloss', s, 0.16, 0xffc23a, V(0, 1.0, -0.08), null, 0.05);
    k.tube('gloss', [V(-0.78, 1.55, 0), V(-0.4, 1.73, 0), V(0, 1.78, 0), V(0.4, 1.73, 0), V(0.78, 1.55, 0)], 0.17, 0xd98b3d, 20, 12);
    for (const q of [-0.78, 0.78]) k.ball('gloss', 0.17, 0xd98b3d, V(q, 1.55, 0), null, 14);
    for (const side of [-1, 1]) for (const [x, h, r] of [[-0.25, 1.28, 0.17], [0.27, 1.22, 0.16], [0.0, 0.82, 0.15], [0.02, 0.45, 0.09]]) k.cyl('gloss', r, r, 0.07, 0xd8321f, V(x * side, h, side * 0.15), [Math.PI / 2, 0, 0], 20);
  } else if (kind === 'fish') {
    k.ball('gloss', 0.62, 0xff9b2f, V(0.08, 0.78, 0), [1.25, 0.82, 0.55], 28);
    for (const q of [-1, 1]) k.cone('gloss', 0.36, 0.62, 0xff7a1a, V(-0.88, 0.78 + q * 0.22, 0), [0, 0, -Math.PI / 2 - q * 0.6], 18, [1, 1, 0.35]);
    k.cone('gloss', 0.25, 0.5, 0xff7a1a, V(0.05, 1.38, 0), [0, 0, 0.5], 16, [1, 1, 0.3]);
    for (const q of [-1, 1]) {
      k.ball('gloss', 0.16, WHITE, V(0.52, 0.92, q * 0.24), null, 16); k.ball('gloss', 0.08, INK, V(0.59, 0.93, q * 0.35), null, 12);
      for (const x of [-0.1, 0.2]) k.ring('gloss', 0.3, 0.035, WHITE, V(x - 0.2, 0.78, q * 0.32), [0, 0.1 * q, -1.2], 18, 2.4);
    }
  } else {
    k.cyl('gloss', 0.42, 0.32, 0.4, 0xd9663b, V(0, 0.2, 0), null, 22); k.ring('gloss', 0.42, 0.06, 0xe67c4e, V(0, 0.4, 0), [Math.PI / 2, 0, 0]);
    k.pill('gloss', 0.28, 0.95, 0x3fae5a, V(0, 1.1, 0), null, 18);
    for (const q of [-1, 1]) { const h = 0.95 + q * 0.12; k.tube('gloss', [V(q * 0.2, h, 0), V(q * 0.58, h, 0), V(q * 0.64, h + 0.2, 0), V(q * 0.64, h + 0.47, 0)], 0.15, 0x3fae5a, 16, 12); k.ball('gloss', 0.15, 0x3fae5a, V(q * 0.64, h + 0.47, 0), null, 14); }
    for (let i = 0; i < 7; i++) k.pill('gloss', 0.018, 0.5, 0xa8e6a0, V(Math.cos(i * 0.9) * 0.27, 1.1, Math.sin(i * 0.9) * 0.27), null, 5);
    for (let i = 0; i < 5; i++) { const a = i / 5 * 6.28; k.ball('gloss', 0.13, 0xff5fa2, V(Math.cos(a) * 0.15, 1.92, Math.sin(a) * 0.15), [1, 0.6, 1], 12); }
    k.ball('gloss', 0.09, GOLD, V(0, 1.98, 0), null, 12);
  }
  k.pop();
}

// The face is made of the building: windows are eyes, blinds are eyelids, the doorway is the mouth and
// the red carpet the tongue. Asleep it is an ordinary shop with its blinds down.
const FRONT = D / 2, BLACK = 0x0f0b14, BONE = 0xe8dcc4, CARPET = 0xa3121e, LAMP = 0xffcf7d, FRAME = 0x241d2c;
function eye(k, side, y, mood) {
  const w = 0.56, h = 0.46, x = side * 0.5;
  k.push(V(x, y, FRONT), [0, 0, mood === 'dizzy' ? side * 0.1 + 0.06 : 0]);
  k.box('matte', w + 0.12, h + 0.12, 0.12, FRAME, V(0, 0, 0.0), null, 0.02, 1);
  k.slab('glow', w, h, 0.1, mood === 'sleep' ? 0xc98a3e : LAMP, V(0, 0, 0.025));
  const blind = (from, to, tilt = 0) => { const n = Math.max(Math.round(Math.abs(from - to) / 0.062), 1); for (let i = 0; i < n; i++) k.slab('matte', w, 0.05, 0.03, i === n - 1 ? 0x6d5f72 : 0x4c4258, V(0, from + (to - from) * (i + 0.5) / n, 0.09), [0.35, 0, tilt]); };
  const pupil = (px, py, pw, ph) => k.box('matte', pw, ph, 0.03, BLACK, V(px, py, 0.085), null, 0.012, 1);
  if (mood === 'sleep') { blind(h / 2, -h / 2 + 0.07); }
  if (mood === 'smug') { pupil(0.1, -0.1, 0.15, 0.17); blind(h / 2, side > 0 ? 0.06 : -0.02); }
  if (mood === 'scream') pupil(-side * 0.05, -0.01, 0.1, 0.12);
  if (mood === 'happy') { pupil(0, 0.04, 0.17, 0.2); for (let i = 0; i < 3; i++) k.box('matte', w + 0.02, 0.085, 0.05, 0x4c4258, V(0, -h / 2 + 0.03 + i * 0.05, 0.1 + (2 - i) * 0.012), null, 0.02, 1); }
  if (mood === 'dizzy') { pupil(side * 0.1, side * 0.08, 0.13, 0.13); blind(h / 2, side > 0 ? -0.04 : 0.12, side * 0.28); }
  // The lintel is the eyebrow.
  const tilt = { sleep: 0, smug: side > 0 ? 0.2 : -0.06, scream: side * -0.36, happy: side * -0.14, dizzy: side * 0.3 }[mood], up = { sleep: 0, smug: side > 0 ? 0.07 : 0, scream: 0.09, happy: 0.07, dizzy: 0.03 }[mood];
  k.box('matte', w + 0.2, 0.085, 0.2, FRAME, V(0, h / 2 + 0.085 + up, 0.06), [0, 0, tilt], 0.015, 1);
  k.box('matte', w + 0.16, 0.06, 0.18, FRAME, V(0, -h / 2 - 0.085, 0.05), null, 0.012, 1);
  k.pop();
}

function face(k, c, floors, mood) {
  const base = (floors - 1) * FH, y = base + (floors === 1 ? 0.86 : 0.64), tall = floors === 1 ? 0.5 : 0.86;
  for (const side of [-1, 1]) eye(k, side, y, mood);
  const F = FRONT, wide = mood === 'scream' ? 0.82 : mood === 'happy' ? 0.7 : 0.46;
  k.box('matte', wide + 0.14, tall + 0.1, 0.12, FRAME, V(0, tall / 2 + 0.06, F + 0.0), null, 0.02, 1);
  if (mood === 'scream' || mood === 'happy') {
    k.slab('matte', wide, tall, 0.12, mood === 'happy' ? 0x5a1a1a : BLACK, V(0, tall / 2 + 0.06, F + 0.012));
    // Half a rolled shutter still hangs in the doorway: teeth.
    const n = mood === 'scream' ? 5 : 4, w = wide / n;
    for (let i = 0; i < n; i++) k.box('matte', w * 0.86, mood === 'scream' ? 0.15 : 0.1, 0.05, BONE, V(-wide / 2 + (i + 0.5) * w, tall + 0.06 - (mood === 'scream' ? 0.08 : 0.055), F + 0.075), null, 0.015, 1);
    if (mood === 'scream') for (let i = 0; i < 4; i++) k.box('matte', w * 0.86, 0.08, 0.05, BONE, V(-wide / 2 + (i + 1) * w, 0.12, F + 0.075), null, 0.015, 1);
    const steps = mood === 'scream' ? 9 : 3, pts = [], width = wide * 0.42;
    for (let i = 0; i <= steps; i++) { const t = i / steps; pts.push(mood === 'scream' ? [F + 0.06 + t * 0.62, 0.16 + 0.06 * Math.sin(t * 5) - t * t * 0.55] : [F + 0.06 + t * 0.22, 0.13 - t * 0.04]); }
    for (let i = 0; i < steps; i++) { const [za, ya] = pts[i], [zb, yb] = pts[i + 1], len = Math.hypot(zb - za, yb - ya); k.push(V(0, (ya + yb) / 2, (za + zb) / 2), [Math.atan2(ya - yb, zb - za), 0, 0]); k.slab('matte', width, 0.03, len + 0.02, CARPET, V(0, 0, 0)); for (const s of [-1, 1]) k.slab('matte', 0.03, 0.034, len + 0.02, 0xc9963c, V(s * (width / 2 - 0.03), 0, 0)); k.pop(); }
  } else {
    k.push(V(-wide / 2, 0.06, F + 0.03), [0, mood === 'dizzy' ? -0.7 : mood === 'smug' ? -0.18 : 0, mood === 'dizzy' ? 0.07 : 0]);
    k.box('matte', wide, tall, 0.07, c.door, V(wide / 2, tall / 2, 0.02), null, 0.015, 1);
    k.slab('glow', wide * 0.6, tall * 0.36, 0.08, 0xd99a4a, V(wide / 2, tall * 0.7, 0.025)); k.ball('metal', 0.028, GOLD, V(wide * 0.86, tall * 0.42, 0.08), null, 8);
    k.pop();
    if (mood === 'dizzy') k.slab('matte', wide, tall, 0.1, BLACK, V(0, tall / 2 + 0.06, F + 0.018));
  }
}

export function house(kind, floors) {
  setSeed(11 + floors); setTone('shop');
  const c = K[kind], k = new Kit(`${kind}_${floors}`), H = FH * floors + 0.12, F = D / 2;
  k.slab('brick', W, H, D, c.wall, V(0, H / 2, 0));
  k.box('matte', W + 0.16, 0.2, D + 0.16, 0x8f8794, V(0, 0.08, 0), null, 0.03, 1);
  for (let f = 1; f < floors; f++) { k.box('matte', W + 0.12, 0.1, D + 0.12, c.trim, V(0, f * FH + 0.06, 0), null, 0.02, 1); k.slab('matte', W + 0.18, 0.03, D + 0.18, c.trim, V(0, f * FH + 0.12, 0)); }
  for (const x of [-1, 1]) for (const z of [-1, 1]) for (let y = 0.28, i = 0; y < H - 0.08; y += 0.17, i++) k.box('matte', i % 2 ? 0.2 : 0.28, 0.15, i % 2 ? 0.28 : 0.2, c.trim, V(x * (W / 2 - (i % 2 ? 0.07 : 0.11)), y, z * (F - (i % 2 ? 0.11 : 0.07))), null, 0.015, 1);
  // Cornice on small brackets, a parapet, and a flat tar roof with a vent.
  k.box('matte', W + 0.36, 0.1, D + 0.36, c.trim, V(0, H + 0.06, 0), null, 0.02, 1); k.box('matte', W + 0.22, 0.12, D + 0.22, c.trim, V(0, H - 0.04, 0), null, 0.02, 1);
  for (let i = 0; i < 9; i++) for (const z of [-1, 1]) k.box('matte', 0.07, 0.16, 0.12, c.trim, V(-0.92 + i * 0.23, H - 0.14, z * (F + 0.06)), null, 0.01, 1);
  k.box('brick', W + 0.1, 0.3, D + 0.1, c.roof, V(0, H + 0.24, 0), null, 0.02, 1); k.box('matte', W + 0.2, 0.06, D + 0.2, c.trim, V(0, H + 0.4, 0), null, 0.015, 1); k.slab('matte', W - 0.1, 0.06, D - 0.1, 0x3a3340, V(0, H + 0.41, 0));
  k.cyl('metal', 0.07, 0.07, 0.3, 0x8a8f98, V(0.72, H + 0.55, -0.55), null, 10); k.cone('metal', 0.12, 0.1, 0x8a8f98, V(0.72, H + 0.74, -0.55), null, 10); k.box('metal', 0.4, 0.26, 0.34, 0x8a8f98, V(-0.62, H + 0.54, -0.5), null, 0.03, 1);
  for (let f = 0; f < floors; f++) {
    const y = f * FH + 0.66;
    if (f < floors - 1) for (const x of f === 0 ? [-0.66, 0.66] : [-0.62, 0, 0.62]) pane(k, V(x, y, F), 0, 0.32, 0.48);
    for (const s of [-1, 1]) pane(k, V(s * W / 2, y, 0.05), s * Math.PI / 2, 0.5, 0.46);
    for (const x of [-0.5, 0.5]) pane(k, V(x, y, -F), Math.PI, 0.4, 0.46);
  }
  if (floors > 1) { for (let i = 0; i < 9; i++) { k.box('matte', 0.2, 0.03, 0.52, i % 2 ? BONE_AWNING : c.a, V(-0.82 + i * 0.205, FH - 0.1, F + 0.23), [0.5, 0, 0], 0.01, 1); k.slab('matte', 0.2, 0.09, 0.02, i % 2 ? BONE_AWNING : c.a, V(-0.82 + i * 0.205, FH - 0.26, F + 0.455)); } }
  // A drainpipe with a bend, and a bell of an alarm: somebody expected this.
  k.cyl('metal', 0.035, 0.035, H - 0.1, 0x6d7280, V(W / 2 + 0.05, H / 2, -F + 0.16), null, 8); k.box('matte', 0.16, 0.2, 0.08, 0xd8321f, V(-W / 2 - 0.04, H - 0.36, F - 0.4), [0, -Math.PI / 2, 0], 0.015, 1);
  // The sign stands on a steel frame, like a real roadside sign.
  for (const x of [-0.42, 0.42]) for (const z of [-0.16, 0.16]) k.slab('metal', 0.05, 0.42, 0.05, 0x5b6070, V(x, H + 0.6, z)); k.slab('metal', 1.06, 0.05, 0.42, 0x5b6070, V(0, H + 0.8, 0)); k.tube('metal', [V(-0.42, H + 0.42, 0.16), V(0, H + 0.61, 0.16), V(0.42, H + 0.8, 0.16)], 0.018, 0x5b6070, 4, 5); k.tube('metal', [V(0.42, H + 0.42, 0.16), V(0, H + 0.61, 0.16), V(-0.42, H + 0.8, 0.16)], 0.018, 0x5b6070, 4, 5);
  for (let i = 0; i < 7; i++) for (const z of [-1, 1]) k.ball('neon', 0.032, 0xffd88a, V(-0.48 + i * 0.16, H + 0.8, z * 0.235), null, 7);
  sign(k, kind, H + 0.82);
  k.shade(0.16);
  setTone(null);
  for (const mood of ['sleep', 'smug', 'scream', 'dizzy', 'happy']) face(k.child(mood), c, floors, mood);
  return k;
}
const BONE_AWNING = 0xd9c9a8;
function pane(k, at, yaw, w, h) {
  k.push(at, [0, yaw, 0]);
  k.box('matte', w + 0.13, h + 0.13, 0.1, 0xfff4e6, V(0, 0, 0.0), null, 0.015, 1); k.slab('glow', w, h, 0.08, LAMP, V(0, 0, 0.025));
  k.slab('matte', 0.025, h, 0.09, 0xfff4e6, V(0, 0, 0.028)); k.slab('matte', w, 0.025, 0.09, 0xfff4e6, V(0, h * 0.14, 0.028)); k.box('matte', w + 0.2, 0.05, 0.16, 0xfff4e6, V(0, -h / 2 - 0.08, 0.03), null, 0.01, 1);
  k.pop();
}

// What hangs under a house that was pulled out of the ground.
export function roots() {
  setSeed(5); setTone(null); const k = new Kit('roots');
  for (let i = 0; i < 24; i++) k.add('matte', new THREE.DodecahedronGeometry(rr(0.12, 0.28), 0), i % 3 ? 0x7a5236 : 0x5f3f2a, V(rr(-0.85, 0.85), rr(-0.16, 0), rr(-0.7, 0.7)), [rr(0, 3), rr(0, 3), 0]);
  for (const [x, z] of [[-0.6, 0.45], [0.7, 0.3], [0.5, -0.5]]) k.tube('metal', [V(x, 0, z), V(x, -0.3, z), V(x + 0.08, -0.4, z), V(x + 0.22, -0.4, z)], 0.05, 0xd9914a, 12, 8);
  for (const [x, z] of [[-0.3, -0.4], [0.1, 0.5]]) k.tube('leaf', [V(x, 0, z), V(x + 0.1, -0.3, z), V(x - 0.05, -0.5, z + 0.1)], 0.03, 0xb08a5a, 10, 5);
  return k;
}
export const KINDS = Object.keys(K);
