// Collects coloured shapes and merges them into one mesh per finish, colours baked into the corners.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { mergeGeometries, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';

export const V = (x, y, z) => new THREE.Vector3(x, y, z);
let seed = 7;
export const setSeed = (s) => { seed = s; };
export const rnd = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
export const rr = (a, b) => a + (b - a) * rnd();
export const pick = (list) => list[Math.floor(rnd() * list.length)];

// Finishes; the game gives each its own material by name (scripts/art/toy_models.gd).
const FINISH = {
  brick: { roughness: 0.8, metalness: 0 }, neon: { roughness: 0.5, metalness: 0 },
  gloss: { roughness: 0.32, metalness: 0 }, matte: { roughness: 0.75, metalness: 0 },
  metal: { roughness: 0.3, metalness: 0.85 }, glow: { roughness: 0.5, metalness: 0 },
  leaf: { roughness: 0.85, metalness: 0 },
};

// The dusk palette: pale paint turns into evening colours, trims into dark ironwork. Lights stay as they are.
const lin = (hex) => new THREE.Color(hex), step01 = (a, b, x) => { const t = Math.min(Math.max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t); };
export const TONES = {
  town: { dark: lin(0x161329), mid: lin(0x3b3357), light: lin(0x7d6a86), trim: lin(0x4a4058), keep: 0.2, sat: 1, gain: 1 },
  shop: { dark: lin(0x1d1426), mid: lin(0x2a1c33), light: lin(0x3a2a44), trim: lin(0x2a2433), keep: 0.9, sat: 1.12, gain: 0.72 },
};
let tone = null;
export const setTone = (name) => { tone = name ? TONES[name] : null; };
function toned(c) {
  if (!tone) return c;
  const l = c.r * 0.3 + c.g * 0.55 + c.b * 0.15, hi = Math.max(c.r, c.g, c.b), s = (hi - Math.min(c.r, c.g, c.b)) / Math.max(hi, 0.001);
  const ramp = l < 0.45 ? tone.dark.clone().lerp(tone.mid, l / 0.45) : tone.mid.clone().lerp(tone.light, (l - 0.45) / 0.55);
  const own = new THREE.Color(l, l, l).lerp(c, Math.min(tone.sat, 1)).multiplyScalar(tone.gain);
  const made = ramp.lerp(own, tone.keep), m = step01(0.62, 0.72, l) * step01(0.32, 0.2, s);
  return made.lerp(tone.trim.clone().multiplyScalar(0.6 + 0.5 * l), m);
}

export class Kit {
  constructor(name) { this.name = name; this.parts = {}; this.children = []; this.at = new THREE.Matrix4(); this.stack = []; }
  push(p = V(0, 0, 0), r = [0, 0, 0], s = [1, 1, 1]) {
    this.stack.push(this.at.clone());
    this.at.multiply(new THREE.Matrix4().compose(p, new THREE.Quaternion().setFromEuler(new THREE.Euler(...r)), new THREE.Vector3(...s)));
  }
  pop() { this.at = this.stack.pop(); }
  child(name) { const k = new Kit(name); this.children.push(k); return k; }
  add(finish, geo, color, p, r, s) {
    let g = geo.index ? geo.toNonIndexed() : geo.clone();
    for (const key of Object.keys(g.attributes)) if (key !== 'position' && key !== 'normal') g.deleteAttribute(key);
    g.morphAttributes = {};
    const m = new THREE.Matrix4().compose(p || V(0, 0, 0), new THREE.Quaternion().setFromEuler(new THREE.Euler(...(r || [0, 0, 0]))), new THREE.Vector3(...(s || [1, 1, 1])));
    m.premultiply(this.at);
    g.applyMatrix4(m);
    if (m.determinant() < 0) { const a = g.attributes.position, n = g.attributes.normal; for (let i = 0; i < a.count; i += 3) for (const t of [a, n]) { const x = t.getX(i), y = t.getY(i), z = t.getZ(i); t.setXYZ(i, t.getX(i + 1), t.getY(i + 1), t.getZ(i + 1)); t.setXYZ(i + 1, x, y, z); } }
    const c = finish === 'glow' || finish === 'neon' ? new THREE.Color(color) 
      : finish === 'leaf' && tone ? new THREE.Color(color).multiply(new THREE.Color(0x5a6a78)) : toned(new THREE.Color(color)), n = g.attributes.position.count, data = new Float32Array(n * 4);
    for (let i = 0; i < n; i++) data.set([c.r, c.g, c.b, 1], i * 4);
    g.setAttribute('color', new THREE.BufferAttribute(data, 4));
    (this.parts[finish] ||= []).push(g);
    return this;
  }
  // Shapes ---------------------------------------------------------------
  box(f, w, h, d, c, p, r, round = 0.06, seg = 2) { return this.add(f, new RoundedBoxGeometry(w, h, d, seg, Math.min(round, w / 2.01, h / 2.01, d / 2.01)), c, p, r); }
  slab(f, w, h, d, c, p, r) { return this.add(f, new THREE.BoxGeometry(w, h, d), c, p, r); }
  ball(f, radius, c, p, s, seg = 18, r) { return this.add(f, new THREE.SphereGeometry(radius, seg, Math.ceil(seg * 0.65)), c, p, r, s); }
  cyl(f, top, bottom, h, c, p, r, seg = 18) { return this.add(f, new THREE.CylinderGeometry(top, bottom, h, seg), c, p, r); }
  cone(f, radius, h, c, p, r, seg = 18, s) { return this.add(f, new THREE.ConeGeometry(radius, h, seg), c, p, r, s); }
  ring(f, radius, tube, c, p, r, seg = 28, arc = Math.PI * 2) { return this.add(f, new THREE.TorusGeometry(radius, tube, 8, seg, arc), c, p, r); }
  pill(f, radius, length, c, p, r, seg = 10) { return this.add(f, new THREE.CapsuleGeometry(radius, length, 4, seg), c, p, r); }
  tube(f, points, radius, c, seg = 16, sides = 8) { return this.add(f, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points), seg, radius, sides), c); }
  plate(f, shape, depth, c, p, r, bevel = 0.03) { return this.add(f, new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: bevel > 0, bevelSize: bevel, bevelThickness: bevel, bevelSegments: 2, curveSegments: 14 }), c, p, r); }
  // Darkens corners that other parts crowd: cheap contact shading, stored with the colour.
  shade(ground = 0.22) {
    for (const list of Object.values(this.parts)) for (const g of list) {
      const p = g.attributes.position, n = g.attributes.normal, c = g.attributes.color;
      for (let i = 0; i < p.count; i++) {
        let k = 1 - ground * Math.max(0, 1 - Math.max(p.getY(i), 0) / 1.4);
        k *= 1 + Math.min(n.getY(i), 0) * 0.22;
        c.setXYZ(i, c.getX(i) * k, c.getY(i) * k, c.getZ(i) * k);
      }
    }
    return this;
  }
  build() {
    const group = new THREE.Group(); group.name = this.name;
    const names = Object.keys(this.parts).sort();
    if (names.length) {
      const merged = names.map((f) => mergeVertices(mergeGeometries(this.parts[f]), 1e-4));
      // One node, several surfaces: GLTFExporter writes a grouped mesh as primitives of one mesh.
      const all = mergeGeometries(merged, true);
      const mesh = new THREE.Mesh(all, names.map((f) => new THREE.MeshStandardMaterial({ name: f, vertexColors: true, ...FINISH[f] })));
      mesh.name = this.name + '_mesh'; group.add(mesh);
    }
    for (const k of this.children) group.add(k.build());
    return group;
  }
  triangles() { let n = 0; for (const l of Object.values(this.parts)) for (const g of l) n += g.attributes.position.count / 3; return n + this.children.reduce((a, k) => a + k.triangles(), 0); }
}
export const roundRect = (w, h, r) => { const s = new THREE.Shape(); const x = -w / 2, y = -h / 2; s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r); s.lineTo(x + w, y + h - r); s.quadraticCurveTo(x + w, y + h, x + w - r, y + h); s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r); s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y); return s; };
