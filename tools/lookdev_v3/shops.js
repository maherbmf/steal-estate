// Carryable shops for the v3 concept pictures: one kind = one giant rooftop sign, one floor = one coin.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { rr } from './util.js';
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const vin = (c, o = {}) => new THREE.MeshPhysicalMaterial({ color: c, roughness: 0.5, clearcoat: 0.35, clearcoatRoughness: 0.4, ...o });
const ms = (g, geo, mat, p, r, s) => { const m = new THREE.Mesh(geo, mat); if (p) m.position.copy(p); if (r) m.rotation.set(...r); if (s) m.scale.set(...s); m.castShadow = m.receiveShadow = true; g.add(m); return m; };
const box = (w, h, d, r = 0.06) => new RoundedBoxGeometry(w, h, d, 4, r);
export const KINDS = {
  donut: { wall: 0xff9ec4, trim: 0xfff4e6, roof: 0xc2497f, door: 0x8d3a63, a: 0xff6aa5 },
  pizza: { wall: 0xff8b4a, trim: 0xfff4e6, roof: 0xc23a25, door: 0x7c2a1c, a: 0xe03c28 },
  fish: { wall: 0x62b5f5, trim: 0xfff4e6, roof: 0x2460ab, door: 0x1c4278, a: 0x2f7fe0 },
  cactus: { wall: 0x84cf6c, trim: 0xfff4e6, roof: 0x2f7f48, door: 0x245a38, a: 0x3fa35c },
};
function sign(g, kind, y) {
  const s = new THREE.Group(); s.position.y = y; g.add(s);
  if (kind === 'donut') {
    ms(s, new THREE.TorusGeometry(0.62, 0.3, 24, 64), vin(0xe0a25e), V(0, 0.86, 0));
    const ic = new THREE.TorusGeometry(0.62, 0.315, 24, 96); const p = ic.attributes.position;
    for (let i = 0; i < p.count; i++) { const a = Math.atan2(p.getY(i), p.getX(i)); if (p.getZ(i) < 0.02 + 0.05 * Math.sin(a * 9)) p.setZ(i, 0.02 + 0.05 * Math.sin(a * 9)); } ic.computeVertexNormals();
    ms(s, ic, vin(0xff5fa2, { roughness: 0.2, clearcoat: 1 }), V(0, 0.86, 0.03));
    const cols = [0xffffff, 0xffd23f, 0x52d3c5, 0x8a6bff];
    for (let i = 0; i < 46; i++) { const a = rr(0, 6.28), b = rr(0.5, 2.6), R = 0.62 + Math.cos(b) * 0.32; ms(s, new THREE.CapsuleGeometry(0.022, 0.09, 4, 8), vin(cols[i % 4]), V(Math.cos(a) * R, 0.86 + Math.sin(a) * R, 0.04 + Math.sin(b) * 0.32), [0, 0, rr(0, 3)]); }
  } else if (kind === 'pizza') {
    const sh = new THREE.Shape(); sh.moveTo(0, -0.95); sh.lineTo(0.72, 0.55); sh.quadraticCurveTo(0, 0.85, -0.72, 0.55); sh.lineTo(0, -0.95);
    ms(s, new THREE.ExtrudeGeometry(sh, { depth: 0.16, bevelEnabled: true, bevelSize: 0.05, bevelThickness: 0.05, bevelSegments: 4 }), vin(0xffc94a, { roughness: 0.35 }), V(0, 1.0, -0.08));
    const cr = new THREE.CatmullRomCurve3([V(-0.78, 0.55, 0), V(-0.4, 0.73, 0), V(0, 0.78, 0), V(0.4, 0.73, 0), V(0.78, 0.55, 0)]);
    ms(s, new THREE.TubeGeometry(cr, 30, 0.17, 16), vin(0xd98b3d), V(0, 1.0, 0)); for (const q of [-0.78, 0.78]) ms(s, new THREE.SphereGeometry(0.17, 20, 14), vin(0xd98b3d), V(q, 1.55, 0));
    for (const [x, y2, r] of [[-0.25, 1.28, 0.17], [0.27, 1.22, 0.16], [0.0, 0.82, 0.15], [0.02, 0.45, 0.09]]) ms(s, new THREE.CylinderGeometry(r, r, 0.07, 28), vin(0xd8321f), V(x, y2, 0.15), [Math.PI / 2, 0, 0]);
  } else if (kind === 'fish') {
    s.position.y = y - 0.22;
    ms(s, new THREE.SphereGeometry(0.62, 40, 28), vin(0xff9b2f, { roughness: 0.25, clearcoat: 1 }), V(0.08, 0.78, 0), null, [1.25, 0.82, 0.55]);
    for (const q of [-1, 1]) ms(s, new THREE.ConeGeometry(0.36, 0.62, 24), vin(0xff7a1a), V(-0.88, 0.78 + q * 0.22, 0), [0, 0, -Math.PI / 2 - q * 0.6], [1, 1, 0.35]);
    ms(s, new THREE.ConeGeometry(0.25, 0.5, 20), vin(0xff7a1a), V(0.05, 1.38, 0), [0, 0, 0.5], [1, 1, 0.3]);
    for (const q of [-1, 1]) { ms(s, new THREE.SphereGeometry(0.15, 20, 16), vin(0xffffff), V(0.52, 0.92, q * 0.24)); ms(s, new THREE.SphereGeometry(0.075, 16, 12), vin(0x14213d), V(0.58, 0.93, q * 0.35)); }
    for (const q of [-0.1, 0.2]) ms(s, new THREE.TorusGeometry(0.3, 0.035, 8, 30, 2.4), vin(0xffffff), V(q - 0.2, 0.78, 0.32), [0, 0.1, -1.2]);
  } else {
    ms(s, new THREE.CylinderGeometry(0.42, 0.32, 0.4, 32), vin(0xd9663b), V(0, 0.2, 0)); ms(s, new THREE.TorusGeometry(0.42, 0.06, 12, 36), vin(0xe67c4e), V(0, 0.4, 0), [Math.PI / 2, 0, 0]);
    const m = vin(0x3fae5a); ms(s, new THREE.CapsuleGeometry(0.28, 0.95, 12, 28), m, V(0, 1.1, 0));
    for (const q of [-1, 1]) { const c = new THREE.CatmullRomCurve3([V(q * 0.2, 0.95 + q * 0.12, 0), V(q * 0.58, 0.95 + q * 0.12, 0), V(q * 0.64, 1.15 + q * 0.12, 0), V(q * 0.64, 1.42 + q * 0.12, 0)]); ms(s, new THREE.TubeGeometry(c, 24, 0.15, 14), m); ms(s, new THREE.SphereGeometry(0.15, 18, 14), m, V(q * 0.64, 1.42 + q * 0.12, 0)); }
    for (let i = 0; i < 5; i++) { const a = i / 5 * 6.28; ms(s, new THREE.SphereGeometry(0.12, 14, 10), vin(0xff5fa2), V(Math.cos(a) * 0.14, 1.92, Math.sin(a) * 0.14), null, [1, 0.6, 1]); } ms(s, new THREE.SphereGeometry(0.08, 14, 10), vin(0xffd23f), V(0, 1.97, 0));
  }
}
// mood: sleep | scream | smug.  carried: hanging dirt and pipes.
export function shop(kind, floors = 1, mood = 'sleep', { carried = false } = {}) {
  const K = KINDS[kind], g = new THREE.Group(); const W = 2.0, D = 1.7, FH = 1.12, H = FH * floors + 0.12;
  const trim = vin(K.trim), wall = vin(K.wall, { roughness: 0.7, clearcoat: 0.1 });
  ms(g, box(W, H, D, 0.12), wall, V(0, H / 2, 0)); ms(g, box(W + 0.18, 0.24, D + 0.18, 0.08), vin(0xcfc4b4, { roughness: 0.9 }), V(0, 0.1, 0));
  for (let f = 1; f < floors; f++) ms(g, box(W + 0.12, 0.13, D + 0.12, 0.05), trim, V(0, f * FH + 0.06, 0));
  for (const x of [-1, 1]) for (const z of [-1, 1]) ms(g, box(0.2, H - 0.1, 0.2, 0.06), trim, V(x * (W / 2 - 0.05), H / 2, z * (D / 2 - 0.05)));
  ms(g, box(W + 0.34, 0.2, D + 0.34, 0.08), trim, V(0, H + 0.04, 0)); ms(g, box(W + 0.16, 0.26, D + 0.16, 0.1), vin(K.roof), V(0, H + 0.24, 0)); sign(g, kind, H + 0.32);
  const F = D / 2, lit = new THREE.MeshStandardMaterial({ color: 0xffe9a8, emissive: 0xffb84a, emissiveIntensity: 0.55, roughness: 0.3 });
  const ink = vin(0x14213d, { roughness: 0.25 }), wht = vin(0xffffff, { roughness: 0.2, clearcoat: 1 });
  for (let f = 0; f < floors - 1; f++) for (const x of (f === 0 ? [-0.66, 0.66] : [-0.62, 0, 0.62])) { if (f === 0 && floors > 1) { } ms(g, box(0.44, 0.56, 0.1, 0.05), trim, V(x, f * FH + 0.66, F + 0.02)); ms(g, box(0.31, 0.43, 0.1, 0.04), lit, V(x, f * FH + 0.66, F + 0.05)); }
  for (let f = 0; f < floors; f++) for (const s of [-1, 1]) { ms(g, box(0.1, 0.56, 0.62, 0.05), trim, V(s * (W / 2 + 0.02), f * FH + 0.66, 0)); ms(g, box(0.1, 0.43, 0.49, 0.04), lit, V(s * (W / 2 + 0.05), f * FH + 0.66, 0)); }
  // face on the top floor; the door is the mouth on one-floor shops, otherwise a mouth of its own
  const ey = (floors - 1) * FH + (floors === 1 ? 0.84 : 0.74), my = (floors - 1) * FH + (floors === 1 ? 0.36 : 0.3);
  for (const x of [-1, 1]) {
    const e = new THREE.Group(); e.position.set(x * 0.42, ey, F + 0.03); g.add(e); const R = mood === 'scream' ? 0.27 : 0.23;
    ms(e, new THREE.SphereGeometry(R + 0.04, 32, 20), trim, V(0, 0, -0.03), null, [1, 1.1, 0.4]); ms(e, new THREE.SphereGeometry(R, 32, 20), wht, V(0, 0, 0.02), null, [1, 1.1, 0.45]);
    if (mood === 'sleep') { ms(e, new THREE.SphereGeometry(R * 1.04, 32, 20), vin(K.a), V(0, 0.0, 0.026), null, [1, 1.1, 0.46]); const c = new THREE.CatmullRomCurve3([V(-R * 0.8, -0.03, 0.1), V(0, -0.1, 0.15), V(R * 0.8, -0.03, 0.1)]); ms(e, new THREE.TubeGeometry(c, 16, 0.022, 8), ink); }
    else { const pr = mood === 'scream' ? 0.085 : 0.11; ms(e, new THREE.SphereGeometry(pr, 20, 16), ink, V(mood === 'scream' ? -x * 0.05 : 0.05, mood === 'scream' ? 0.02 : -0.02, mood === 'scream' ? 0.135 : 0.1), null, [1, 1, 0.45]); ms(e, new THREE.SphereGeometry(pr * 0.35, 10, 8), wht, V(0.03 - (mood === 'scream' ? x * 0.05 : -0.04), 0.05, mood === 'scream' ? 0.168 : 0.135)); if (mood === 'smug') ms(e, new THREE.SphereGeometry(R * 1.04, 32, 20, 0, 6.3, 0, 1.25), vin(K.a), V(0, 0, 0.026), null, [1, 1.1, 0.46]); }
    ms(g, new THREE.CapsuleGeometry(0.05, 0.26, 6, 12), vin(K.roof), V(x * 0.43, ey + (mood === 'scream' ? 0.4 : 0.34), F + 0.08), [0, 0, Math.PI / 2 + x * (mood === 'scream' ? -0.42 : 0.12)]);
  }
  if (mood === 'scream') { ms(g, new THREE.SphereGeometry(0.27, 32, 22), trim, V(0, my, F - 0.01), null, [1.1, 0.98, 0.4]); ms(g, new THREE.SphereGeometry(0.23, 32, 22), vin(0x5a1020), V(0, my, F + 0.03), null, [1.1, 0.98, 0.4]); ms(g, new THREE.SphereGeometry(0.14, 24, 16), vin(0xff6a7a), V(0, my - 0.11, F + 0.085), null, [1.1, 0.6, 0.35]); ms(g, box(0.28, 0.08, 0.06, 0.02), wht, V(0, my + 0.15, F + 0.11)); }
  else if (floors === 1) { ms(g, box(0.5, 0.56, 0.1, 0.1), trim, V(0, 0.36, F + 0.02)); ms(g, box(0.38, 0.5, 0.1, 0.09), vin(K.door), V(0, 0.33, F + 0.05)); ms(g, new THREE.SphereGeometry(0.035, 12, 10), vin(0xffd23f), V(0.11, 0.33, F + 0.12)); }
  else { const c = new THREE.CatmullRomCurve3([V(-0.16, my + 0.04, F + 0.03), V(0, my - 0.03, F + 0.05), V(0.18, my + (mood === 'smug' ? 0.1 : 0.04), F + 0.03)]); ms(g, new THREE.TubeGeometry(c, 16, 0.03, 8), ink); }
  if (floors > 1) { ms(g, box(0.56, 0.84, 0.1, 0.12), trim, V(0, 0.46, F + 0.02)); ms(g, box(0.43, 0.75, 0.1, 0.1), vin(K.door), V(0, 0.42, F + 0.05)); ms(g, new THREE.SphereGeometry(0.04, 12, 10), vin(0xffd23f), V(0.13, 0.42, F + 0.12));
    const n = 8; for (let i = 0; i < n; i++) ms(g, box(0.235, 0.06, 0.5, 0.025), vin(i % 2 ? 0xffffff : K.a), V(-0.82 + i * 0.234, FH - 0.12, F + 0.22), [0.5, 0, 0]); }
  if (carried) { const dm = new THREE.MeshStandardMaterial({ color: 0x6b4630, roughness: 1 }); for (let i = 0; i < 26; i++) ms(g, new THREE.DodecahedronGeometry(rr(0.1, 0.26), 0), dm, V(rr(-0.85, 0.85), rr(-0.14, 0.0), rr(-0.7, 0.7)), [rr(0, 3), rr(0, 3), 0]);
    for (const [x, z] of [[-0.6, 0.45], [0.7, 0.3], [0.5, -0.5]]) { const c = new THREE.CatmullRomCurve3([V(x, 0, z), V(x, -0.28, z), V(x + 0.08, -0.36, z), V(x + 0.2, -0.36, z)]); ms(g, new THREE.TubeGeometry(c, 16, 0.045, 10), vin(0xc9803f, { metalness: 0.7, roughness: 0.35 })); } }
  return g;
}
