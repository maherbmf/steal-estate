// The crew: Oinkers (piggy bank), Vaultie (walking safe), Sackett (money bag), Ching (cash register).
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { rr, rnd, canvas, toTex, wrapCyl, fbm, pixels } from './util.js';
import * as T from './tex.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const INK = 0x1a2238;
let PH = 0, BOB = 0; export const setPhase = (p) => { PH = p; };
// soft edge light on characters (keeps them readable against the busy town)
export function rimify(root, color = 0xfff1dc, k = 0.32) {
  const col = new THREE.Color(color);
  root.traverse(o => {
    if (!o.isMesh) return;
    for (const m of (Array.isArray(o.material) ? o.material : [o.material])) {
      if (!m || m.userData.rim || !(m.isMeshStandardMaterial)) continue;
      m.userData.rim = true;
      m.onBeforeCompile = (sh) => {
        sh.uniforms.rimCol = { value: col }; sh.uniforms.rimK = { value: k };
        sh.fragmentShader = 'uniform vec3 rimCol; uniform float rimK;\n' + sh.fragmentShader.replace('#include <emissivemap_fragment>',
          '#include <emissivemap_fragment>\n  float rimF = pow(1.0 - clamp(dot(normalize(normal), normalize(vViewPosition)), 0.0, 1.0), 3.0);\n  totalEmissiveRadiance += rimCol * rimF * rimK * (0.6 + 0.4 * clamp(normal.y + 0.5, 0.0, 1.0));');
      };
      m.customProgramCacheKey = () => 'rim';
    }
  });
  return root;
}

// ---------- materials
const ceramic = (color, o = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: 0.3, clearcoat: 1, clearcoatRoughness: 0.12, ...o });
const vinyl = (color, o = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: 0.48, clearcoat: 0.4, clearcoatRoughness: 0.35, ...o });
const cloth = (color, o = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: 0.85, sheen: 1, sheenRoughness: 0.45, sheenColor: new THREE.Color(color).lerp(new THREE.Color(0xffffff), 0.35), ...o });
const gold = () => new THREE.MeshPhysicalMaterial({ color: 0xf2c35a, metalness: 1, roughness: 0.26, clearcoat: 0.5 });
const chrome = () => new THREE.MeshPhysicalMaterial({ color: 0xe8ecf2, metalness: 1, roughness: 0.14 });

function sh(m) { m.castShadow = true; m.receiveShadow = true; return m; }
function mesh(geo, mat, parent, pos, rot, scale) {
  const m = sh(new THREE.Mesh(geo, mat));
  if (pos) m.position.copy(pos); if (rot) m.rotation.set(...rot); if (scale) m.scale.set(...scale);
  parent.add(m); return m;
}

// ---------- eyes: glossy ball with painted iris + body-coloured lid for attitude
function eye(parent, pos, r, iris, lidColor, { lid = 0.42, slant = 0, look = [0, 0] } = {}) {
  const g = new THREE.Group(); g.position.copy(pos); parent.add(g);
  const ball = mesh(new THREE.SphereGeometry(r, 48, 32), new THREE.MeshPhysicalMaterial({ map: T.eyeTex(iris), roughness: 0.08, clearcoat: 1, clearcoatRoughness: 0.02 }), g);
  ball.rotation.set(-look[1], look[0], 0);
  const lidG = new THREE.Group(); g.add(lidG); lidG.rotation.z = slant;
  const lm = typeof lidColor === 'object' ? lidColor : vinyl(lidColor);
  const l = mesh(new THREE.SphereGeometry(r * 1.07, 48, 24, 0, Math.PI * 2, 0, Math.PI * lid), lm, lidG);
  l.material.side = THREE.DoubleSide; l.rotation.x = 0.2;
  // lid rim
  const rim = mesh(new THREE.TorusGeometry(r * 1.07 * Math.sin(Math.PI * lid), r * 0.09, 10, 40), lm, lidG);
  rim.rotation.x = Math.PI / 2 + 0.2; rim.position.set(0, Math.cos(Math.PI * lid) * r * 1.07 * Math.cos(0.2), Math.cos(Math.PI * lid) * r * 1.07 * Math.sin(0.2));
  return g;
}

// ---------- domino mask wrapped round a cylinder of radius R, eyes poking through, knot + tails at the back
function mask(parent, y, R, es, er, { band = true, flat = false, irises = '#5b3a1c', lid, lidOpts = {}, zOff = 0 } = {}) {
  const g = new THREE.Group(); g.position.y = y; parent.add(g);
  const w = es + er * 2.1, h = er * 1.55;
  const s = new THREE.Shape();
  s.moveTo(-w, 0); s.bezierCurveTo(-w, h * 1.1, -es * 0.4, h * 1.25, 0, h * 0.7); s.bezierCurveTo(es * 0.4, h * 1.25, w, h * 1.1, w, 0);
  s.bezierCurveTo(w, -h * 1.05, es * 0.5, -h * 1.15, 0, -h * 0.45); s.bezierCurveTo(-es * 0.5, -h * 1.15, -w, -h * 1.05, -w, 0);
  for (const sx of [-1, 1]) { const hp = new THREE.Path(); hp.absellipse(sx * es, er * 0.05, er * 1.12, er * 1.02, 0, Math.PI * 2, false, 0); s.holes.push(hp); }
  const geo = new THREE.ExtrudeGeometry(s, { depth: 0.02, bevelEnabled: true, bevelThickness: 0.012, bevelSize: 0.012, bevelSegments: 3, curveSegments: 40 });
  if (!flat) wrapCyl(geo, R); else geo.translate(0, 0, R);
  const fab = cloth(INK, { sheenColor: new THREE.Color(0x5a6a9a), normalMap: T.fabric(), normalScale: new THREE.Vector2(0.8, 0.8) });
  mesh(geo, fab, g).position.z = zOff;
  if (band && !flat) {
    const b = mesh(new THREE.CylinderGeometry(R + 0.012, R + 0.012, h * 0.75, 72, 1, true), fab, g); b.material.side = THREE.DoubleSide;
    // knot + two tails at the back
    const kn = mesh(new THREE.SphereGeometry(0.06, 20, 14), fab, g, V(0, 0, -R - 0.03), null, [1.2, 0.9, 0.7]);
    for (const sx of [-1, 1]) {
      const tg = new THREE.PlaneGeometry(0.09, 0.38, 2, 12); const p = tg.attributes.position;
      for (let i = 0; i < p.count; i++) { const yy = p.getY(i); const t = 0.19 - yy; p.setZ(i, -t * 0.55 - Math.sin(t * 9) * 0.04); p.setX(i, p.getX(i) + sx * t * 0.35); p.setY(i, yy - 0.19); }
      tg.computeVertexNormals();
      const tm = mesh(tg, fab, g, V(sx * 0.03, 0, -R - 0.05)); tm.material = fab.clone(); tm.material.side = THREE.DoubleSide;
    }
  }
  const eyes = [];
  for (const sx of [-1, 1]) {
    const a = (sx * es) / R; const rr_ = flat ? R + er * 0.1 + zOff : R - er * 0.25;
    const p = flat ? V(sx * es, er * 0.05, rr_) : V(Math.sin(a) * rr_, er * 0.05, Math.cos(a) * rr_);
    const e = eye(g, p, er, irises, lid, { ...lidOpts, slant: (lidOpts.slant || 0) * sx });
    if (!flat) e.rotation.y = a;
    eyes.push(e);
  }
  return g;
}

// ---------- rubber-hose limb + glove / sneaker
function hose(parent, pts, r, mat) {
  const c = new THREE.CatmullRomCurve3(pts);
  const SEG = 40, RS = 16; const tg = new THREE.TubeGeometry(c, SEG, r, RS, false); const p = tg.attributes.position;
  const f = (t) => (1.1 - t * 0.22) * (1 - 0.07 * Math.exp(-(((t - 0.5) / 0.07) ** 2))) + 0.035 * Math.sin(t * 70) * Math.exp(-(((t - 0.5) / 0.09) ** 2));
  for (let i = 0; i <= SEG; i++) { const t = i / SEG; const cp = c.getPointAt(t); const k = f(t); for (let j = 0; j <= RS; j++) { const idx = i * (RS + 1) + j; const v = V(p.getX(idx), p.getY(idx), p.getZ(idx)).sub(cp).multiplyScalar(k).add(cp); p.setXYZ(idx, v.x, v.y, v.z); } }
  tg.computeVertexNormals();
  mesh(tg, mat, parent);
  mesh(new THREE.SphereGeometry(r * 1.1, 14, 10), mat, parent, pts[0]); mesh(new THREE.SphereGeometry(r * 0.88, 14, 10), mat, parent, pts[pts.length - 1]);
  return c;
}
const gloveMat = () => new THREE.MeshPhysicalMaterial({ color: 0xfdfaf3, roughness: 0.6, sheen: 0.6, sheenColor: new THREE.Color(0xffffff), clearcoat: 0.15 });
function glove(parent, pos, dir, { fist = false, side = 1, spin = 0 } = {}) {
  const g = new THREE.Group(); g.position.copy(pos); g.scale.setScalar(1.18); parent.add(g);
  const q = new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), dir.clone().normalize()); g.quaternion.copy(q); g.rotateY(spin);
  const m = gloveMat();
  mesh(new THREE.TorusGeometry(0.07, 0.03, 12, 28), m, g, V(0, 0.0, 0), [Math.PI / 2, 0, 0]);
  mesh(new THREE.SphereGeometry(0.1, 24, 18), m, g, V(0, 0.1, 0), null, [1.05, 0.95, 0.75]);
  for (let i = 0; i < 3; i++) {
    const fx = (i - 1) * 0.055;
    if (fist) mesh(new THREE.SphereGeometry(0.042, 14, 10), m, g, V(fx, 0.17, 0.05));
    else { const f = mesh(new THREE.CapsuleGeometry(0.032, 0.075, 6, 12), m, g, V(fx * 1.1, 0.215, 0.0)); f.rotation.z = -fx * 2.2; }
  }
  const th = mesh(new THREE.CapsuleGeometry(0.03, 0.06, 6, 12), m, g, V(side * 0.09, 0.11, 0.03)); th.rotation.z = -side * 0.9;
  // stitch lines on the back
  for (let i = 0; i < 3; i++) mesh(new THREE.CapsuleGeometry(0.006, 0.07, 4, 6), new THREE.MeshStandardMaterial({ color: 0xd8d2c4 }), g, V((i - 1) * 0.035, 0.1, -0.072));
  return g;
}
function sneaker(parent, pos, yaw, upper, accent, pitch = 0) {
  const g = new THREE.Group(); g.position.copy(pos); g.rotation.set(pitch, yaw, 0); parent.add(g);
  const white = vinyl(0xfbf8f0, { roughness: 0.6 });
  mesh(new RoundedBoxGeometry(0.2, 0.06, 0.34, 4, 0.025), white, g, V(0, 0.03, 0.03));
  mesh(new RoundedBoxGeometry(0.203, 0.018, 0.343, 2, 0.008), vinyl(accent), g, V(0, 0.035, 0.03));
  const up = mesh(new THREE.SphereGeometry(0.11, 28, 20), vinyl(upper), g, V(0, 0.1, -0.02), null, [0.88, 0.7, 1.35]);
  mesh(new THREE.SphereGeometry(0.075, 20, 14), white, g, V(0, 0.075, 0.12), null, [1.1, 0.7, 1.0]);
  mesh(new THREE.TorusGeometry(0.06, 0.018, 8, 20), vinyl(accent), g, V(0, 0.17, -0.06), [Math.PI / 2 + 0.3, 0, 0]);
  for (let i = 0; i < 3; i++) mesh(new RoundedBoxGeometry(0.09, 0.012, 0.022, 2, 0.005), white, g, V(0, 0.155 - i * 0.012, 0.03 + i * 0.035), [-0.5, 0, 0]);
  // side swoosh stripe
  for (const sx of [-1, 1]) mesh(new THREE.TorusGeometry(0.07, 0.01, 6, 20, 2.2), vinyl(accent), g, V(sx * 0.095, 0.085, 0.0), [0, sx * Math.PI / 2, 2.3]);
  return g;
}
function legsAndShoes(g, { hipY, hipX, mat, upper, accent, run = 0, r = 0.075 }) {
  for (const sx of [-1, 1]) {
    // leg phase: forward-most at f=0; stance (planted, sliding back) while sin(f)>0, swing (lifted, coming forward) while sin(f)<0
    const f = PH + (sx > 0 ? 0 : Math.PI);
    const z = run * 0.34 * Math.cos(f), swing = run ? Math.max(0, -Math.sin(f)) : 0;
    const lift = 0.26 * Math.pow(swing, 1.3) * run;
    const hip = V(sx * hipX, hipY, 0);
    const foot = V(sx * (hipX + 0.02), 0.11 + lift - BOB, z);
    const kneeFwd = 0.06 * run + 0.16 * swing * run;
    const knee = V(sx * (hipX + 0.03), (hip.y + foot.y) * 0.5 + 0.03 + lift * 0.25, (z * 0.5) + kneeFwd);
    hose(g, [hip, knee, foot.clone().add(V(0, 0.04, -0.02))], r, mat);
    const pitch = run ? (swing > 0 ? -0.45 * Math.cos(f) - 0.15 : -0.2 * Math.cos(f)) : 0;
    sneaker(g, foot.clone().add(V(0, -0.1, 0)), 0, upper, accent, pitch);
  }
}
function armsAndGloves(g, { shoulderY, shoulderX, mat, pose = 'idle', r = 0.064, R = {}, L = {} }) {
  const arms = { idle: [[0.35, -0.36, 0.1], [0.35, -0.36, 0.1]], wave: [[0.35, -0.36, 0.1], [0.32, 0.42, 0.1]], run: [[0.22, -0.2, -0.32], [0.34, 0.5, 0.12]], reach: [[0.36, 0.08, 0.36], [0.36, 0.0, 0.4]], carry: [[0.3, 0.92, 0.12], [0.3, 0.92, 0.12]], hips: [[0.18, -0.18, -0.05], [0.18, -0.18, -0.05]] }[pose];
  [-1, 1].forEach((sx, i) => {
    let [ox, oy, oz] = arms[i];
    // an arm swings with the opposite leg: left arm (sx=-1) with the right leg (phase PH)
    const af = PH + (sx < 0 ? 0 : Math.PI);
    if (pose === 'run' && i === 0) { oz = 0.3 * Math.cos(af); oy = -0.22 + 0.12 * Math.max(0, Math.cos(af)) + 0.03 * Math.sin(2 * PH); ox = 0.2 + 0.05 * Math.max(0, -Math.cos(af)); }
    if (pose === 'run' && i === 1) { oy += 0.035 * Math.sin(2 * PH - 0.9); oz += 0.03 * Math.cos(PH); }
    if (pose === 'reach') { oz += 0.16 * Math.cos(af); oy += 0.07 * Math.sin(af) + 0.03 * Math.sin(2 * PH); }
    const sh_ = V(sx * shoulderX, shoulderY, 0);
    const hand = V(sx * (shoulderX + ox), shoulderY + oy, oz);
    const mid = sh_.clone().lerp(hand, 0.5).add(V(sx * 0.07, oy > 0 ? -0.02 : 0.06, 0));
    const c = hose(g, [sh_, mid, hand], r, mat);
    const dir = c.getTangent(1);
    const o = (i ? R : L);
    glove(g, hand.clone().add(dir.clone().multiplyScalar(0.03)), dir, { side: -sx, fist: o.fist, spin: o.spin || 0 });
  });
}
function shadowBlob(g, r = 0.55) {
  const c = canvas(128, 128); const x = c.getContext('2d'); const gr = x.createRadialGradient(64, 64, 0, 64, 64, 64);
  gr.addColorStop(0, 'rgba(20,15,30,0.55)'); gr.addColorStop(1, 'rgba(20,15,30,0)'); x.fillStyle = gr; x.fillRect(0, 0, 128, 128);
  const m = new THREE.Mesh(new THREE.PlaneGeometry(r * 2, r * 2), new THREE.MeshBasicMaterial({ map: toTex(c, { wrap: false }), transparent: true, depthWrite: false }));
  m.rotation.x = -Math.PI / 2; m.position.y = 0.012; g.add(m);
}

// ---------- props the crew carry
export function deedCard(street, col) {
  const g = new THREE.Group();
  const geo = new RoundedBoxGeometry(0.36, 0.5, 0.012, 2, 0.006);
  const m = mesh(geo, new THREE.MeshPhysicalMaterial({ map: T.deed(street, col), roughness: 0.55, clearcoat: 0.3 }), g);
  const p = geo.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, p.getZ(i) + Math.pow(p.getX(i), 2) * 0.5); geo.computeVertexNormals();
  return g;
}
export function banknote() {
  const geo = new THREE.PlaneGeometry(0.3, 0.14, 8, 2); const p = geo.attributes.position;
  const k = rr(-1.5, 1.5); for (let i = 0; i < p.count; i++) p.setZ(i, Math.sin(p.getX(i) * 10) * 0.02 * k);
  geo.computeVertexNormals();
  return sh(new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ map: T.bill(), roughness: 0.7, side: THREE.DoubleSide })));
}
let coinFace;
export function coin(r = 0.1) {
  const g = new THREE.Group(); const m = gold();
  if (!coinFace) {
    const c = canvas(256, 256); const x = c.getContext('2d');
    const gr = x.createRadialGradient(100, 90, 10, 128, 128, 128); gr.addColorStop(0, '#fff1b8'); gr.addColorStop(0.6, '#f2c35a'); gr.addColorStop(1, '#b8862a');
    x.fillStyle = gr; x.fillRect(0, 0, 256, 256); x.strokeStyle = '#a8791f'; x.lineWidth = 8; x.beginPath(); x.arc(128, 128, 104, 0, 7); x.stroke();
    for (let i = 0; i < 48; i++) { const a = i / 48 * Math.PI * 2; x.fillStyle = '#c99a3a'; x.beginPath(); x.arc(128 + Math.cos(a) * 92, 128 + Math.sin(a) * 92, 3, 0, 7); x.fill(); }
    x.fillStyle = '#a8791f'; x.font = 'bold 130px Georgia, serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('$', 128, 134);
    x.fillStyle = '#fff3c4'; x.fillText('$', 124, 128);
    for (let i = 0; i < 40; i++) { x.strokeStyle = `rgba(${rr(0, 1) < 0.5 ? '255,250,220' : '120,80,20'},${rr(0.15, 0.4)})`; x.lineWidth = rr(0.5, 1.5); const a = rr(20, 236), b = rr(20, 236); x.beginPath(); x.moveTo(a, b); x.lineTo(a + rr(-30, 30), b + rr(-8, 8)); x.stroke(); }
    coinFace = new THREE.MeshPhysicalMaterial({ map: toTex(c, { wrap: false }), metalness: 0.85, roughness: 0.3, clearcoat: 0.6 });
  }
  mesh(new THREE.CylinderGeometry(r, r, r * 0.22, 40), [m, coinFace, coinFace], g, null, [Math.PI / 2, 0, 0]);
  mesh(new THREE.TorusGeometry(r * 0.92, r * 0.07, 8, 40), m, g, V(0, 0, r * 0.11));
  mesh(new THREE.TorusGeometry(r * 0.92, r * 0.07, 8, 40), m, g, V(0, 0, -r * 0.11));
  return g;
}

// =========================================================== OINKERS
let _pig; function pigTex() { if (_pig) return _pig; return (_pig = pigTex_()); }
function pigTex_() {
  const W = 1024, H = 512; const c = canvas(W, H); const g = c.getContext('2d');
  pixels(g, W, H, (x, y) => { const v = y / H; const n = fbm(x / 120, y / 120, 3, 8, 2); const b = 1 - Math.max(0, v - 0.55) * 0.5; return [255 * b, (160 + n * 14) * b, (190 + n * 10) * b]; });
  // gold pinstripe bands
  g.fillStyle = '#e8b64a'; g.fillRect(0, H * 0.71, W, 7); g.fillRect(0, H * 0.745, W, 3);
  // painted daisies on the sides (u ~ 0 and 0.5 are the flanks)
  const daisy = (x, y, s) => {
    for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2; g.fillStyle = '#ffffff'; g.beginPath(); g.ellipse(x + Math.cos(a) * s, y + Math.sin(a) * s, s * 0.75, s * 0.38, a, 0, 7); g.fill(); }
    g.fillStyle = '#ffc733'; g.beginPath(); g.arc(x, y, s * 0.5, 0, 7); g.fill();
  };
  for (const u of [0.0, 0.5, 1.0]) { daisy(u * W, H * 0.52, 22); daisy(u * W + 50, H * 0.6, 14); daisy(u * W - 46, H * 0.43, 12); for (let i = 0; i < 6; i++) { g.fillStyle = '#5fae6a'; g.beginPath(); g.ellipse(u * W + rr(-70, 70), H * 0.52 + rr(-50, 60), 9, 4, rr(0, 3), 0, 7); g.fill(); } }
  // blush cheeks near the front (u = 0.25)
  for (const du of [-0.075, 0.075]) { const x = (0.25 + du) * W, y = H * 0.56; const gr = g.createRadialGradient(x, y, 0, x, y, 40); gr.addColorStop(0, 'rgba(255,90,130,0.55)'); gr.addColorStop(1, 'rgba(255,90,130,0)'); g.fillStyle = gr; g.fillRect(x - 40, y - 40, 80, 80); }
  return toTex(c, { wrap: false });
}
export function oinkers(pose = 'idle', { cape = true, deed = false, carry = null } = {}) {
  const root = new THREE.Group(); const g = new THREE.Group(); root.add(g);
  const pink = 0xff9fbe; const bodyMat = ceramic(0xffffff, { map: pigTex() });
  const BY = 1.0, R = 0.6;
  const body = mesh(new THREE.SphereGeometry(R, 72, 54), bodyMat, g, V(0, BY, 0), null, [1, 0.93, 0.96]);
  // coin slot + coin going in
  mesh(new RoundedBoxGeometry(0.36, 0.05, 0.09, 3, 0.02), new THREE.MeshStandardMaterial({ color: 0x2a0f1c, roughness: 0.9 }), g, V(0, BY + R * 0.93 - 0.005, -0.02));
  const cn = coin(0.14); cn.position.set(0.0, BY + R * 0.93 + 0.09 + (pose === 'run' ? Math.max(0, Math.sin(2 * PH - 1.2)) * 0.035 : 0), -0.02); cn.rotation.x = -0.25 + (pose === 'run' ? Math.sin(2 * PH - 1.5) * 0.12 : 0); cn.rotation.z = Math.sin(PH * 2 - 1.0) * 0.16; if (!carry) g.add(cn); else { carry.position.set(0, BY + 0.83, 0); carry.rotation.set(-0.14, 0.12, 0.1); g.add(carry); }
  // snout
  const prof = [V(0, 0, 0), V(0.17, 0, 0), V(0.2, 0.03, 0), V(0.205, 0.12, 0), V(0.19, 0.155, 0), V(0.12, 0.172, 0), V(0, 0.176, 0)].map(v => new THREE.Vector2(v.x, v.y));
  const sn = mesh(new THREE.LatheGeometry(prof, 48), ceramic(0xffb7cc), g, V(0, BY - 0.1, R * 0.96 - 0.06), [Math.PI / 2, 0, 0]);
  for (const sx of [-1, 1]) mesh(new THREE.SphereGeometry(0.045, 20, 14), new THREE.MeshPhysicalMaterial({ color: 0x8a2d4c, roughness: 0.5 }), g, V(sx * 0.065, BY - 0.1, R * 0.96 + 0.115), null, [0.8, 1.15, 0.45]);
  // ears with inner ear, tips flopped forward
  for (const sx of [-1, 1]) {
    const eg = new THREE.Group(); eg.position.set(sx * 0.32, BY + 0.45, 0.02); const fl = pose === 'run' ? Math.sin(2 * PH - 1.1 + sx * 0.3) : 0; eg.rotation.set(0.25 - 0.22 * fl - (pose === 'run' ? 0.18 : 0), 0, -sx * (0.42 + 0.08 * fl)); g.add(eg);
    const outer = new THREE.SphereGeometry(1, 40, 24); const p = outer.attributes.position;
    for (let i = 0; i < p.count; i++) { const y = p.getY(i); const k = 1 - Math.max(0, y) * 0.72; p.setXYZ(i, p.getX(i) * k * 0.16, y * 0.19, p.getZ(i) * k * 0.055 + Math.pow(Math.max(0, y), 2) * 0.07); }
    outer.computeVertexNormals();
    mesh(outer, ceramic(pink), eg, V(0, 0.12, 0));
    const inner = outer.clone(); mesh(inner, ceramic(0xff7aa2, { roughness: 0.5 }), eg, V(0, 0.1, 0.035), null, [0.65, 0.75, 0.6]);
  }
  // curly tail
  const tp = []; for (let i = 0; i <= 40; i++) { const t = i / 40 * Math.PI * 3.2; tp.push(V(Math.cos(t) * 0.06, Math.sin(t) * 0.06 + i * 0.002, -i * 0.006)); }
  const tail = mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(tp), 80, 0.022, 10), ceramic(pink), g, V(0, BY - 0.05, -R * 0.96 + 0.02)); tail.rotation.z = pose === 'run' ? Math.sin(2 * PH - 0.6) * 0.5 : 0;
  // mask + smug eyes
  mask(g, BY + 0.1, R * 0.985, 0.14, 0.098, { irises: '#6b3d1e', lid: ceramic(pink), lidOpts: { lid: 0.3, slant: -0.18 } });
  // tiny eyebrows painted? -> raised brow tufts
  // limbs
  const limb = vinyl(0xff8fb0);
  const run = pose === 'run' ? 1 : 0;
  BOB = run ? 0.085 * Math.abs(Math.sin(PH)) : 0;
  legsAndShoes(g, { hipY: 0.55, hipX: 0.2, mat: limb, upper: 0xff4d3d, accent: 0xffc733, run: run ? 0.9 : 0 });
  armsAndGloves(g, { shoulderY: BY - 0.05, shoulderX: R * 0.9, mat: limb, pose: carry ? 'carry' : pose === 'run' ? 'run' : (pose === 'wave' ? 'wave' : 'idle'), R: { fist: false } });
  if (cape) {
    // collar band + clasp + flowing velvet cape with gold hem
    const by = BY + 0.36, br = Math.sqrt(R * R - 0.36 * 0.36) * 0.98;
    const capeMat = cloth(0xd8262f, { sheenColor: new THREE.Color(0xff8a8a), side: THREE.DoubleSide, normalMap: T.fabric(), normalScale: new THREE.Vector2(0.6, 0.6) });
    const cg = new THREE.PlaneGeometry(1.25, 1.4, 30, 30); const p = cg.attributes.position;
    const flow = run ? 1 : 0.25;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i); const t = 0.7 - y; // 0 top .. 1.4 bottom
      const spread = 0.42 + t * 0.35;
      const nx = (x / 0.62) * spread;
      const wave = Math.sin(nx * 7 + t * 4 - PH * 2) * 0.05 * t + Math.sin(nx * 3 - t * 6 + PH) * 0.03 * t + Math.sin(nx * 15) * 0.022 * Math.min(1, t * 2);
      const back = -Math.sqrt(Math.max(0, 0.18 - nx * nx * 0.3)) - t * (0.12 + flow * 0.65);
      p.setXYZ(i, nx - t * t * 0.22 * flow, by - 0.02 - t * (1 - flow * 0.45) * 0.95 + wave * flow + t * t * 0.12 * flow, back + wave);
    }
    cg.computeVertexNormals();
    // gold trim via vertex colours
    const cols = []; for (let i = 0; i < p.count; i++) { const yy = cg.attributes.uv.getY(i); const e = yy < 0.05 ? 1 : 0; cols.push(e ? 1.0 : 1, e ? 0.8 : 1, e ? 0.3 : 1); }
    cg.setAttribute('color', new THREE.Float32BufferAttribute(cols, 3)); capeMat.vertexColors = true;
    mesh(cg, capeMat, g);
  }
  if (deed) { const d = deedCard('GOLD BAR BLVD', '#ffc733'); d.position.set(0.98, BY + 0.98, 0.16); d.rotation.set(-0.1, -0.35, -0.12); g.add(d); }
  if (pose === 'run') {
    const contact = Math.pow(1 - Math.abs(Math.sin(PH)), 3); // 1 at each foot strike
    g.rotation.set(0.2 + 0.035 * Math.sin(2 * PH + 0.5), 0.09 * Math.sin(PH), 0.065 * Math.cos(PH)); g.position.z = 0.1; g.position.y = BOB;
    body.scale.set(1 + 0.05 * contact, 0.93 - 0.07 * contact + 0.03 * (1 - contact), 0.96 + 0.04 * contact);
  }
  BOB = 0;
  shadowBlob(root, 0.7);
  return root;
}

// =========================================================== VAULTIE
export function vaultie(pose = 'idle') {
  const root = new THREE.Group(); const g = new THREE.Group(); root.add(g);
  const steel = 0xa9bcdc; const en = T.enamelChipped();
  const bodyMat = new THREE.MeshPhysicalMaterial({ color: steel, metalness: 0.2, roughness: 0.4, roughnessMap: en.roughnessMap, map: en.map, clearcoat: 0.8, clearcoatRoughness: 0.2 });
  const BY = 1.0, Wd = 1.0, Ht = 1.18, Dp = 0.86;
  mesh(new RoundedBoxGeometry(Wd, Ht, Dp, 6, 0.07), bodyMat, g, V(0, BY, 0));
  // plinth and top lip
  const dark = new THREE.MeshPhysicalMaterial({ color: 0x6f84aa, metalness: 0.3, roughness: 0.35, clearcoat: 0.6 });
  mesh(new RoundedBoxGeometry(Wd + 0.06, 0.1, Dp + 0.06, 3, 0.03), dark, g, V(0, BY - Ht / 2 + 0.03, 0));
  mesh(new RoundedBoxGeometry(Wd + 0.06, 0.08, Dp + 0.06, 3, 0.03), dark, g, V(0, BY + Ht / 2 - 0.02, 0));
  // door with gold pinstripe + name
  const door = mesh(new RoundedBoxGeometry(0.8, 0.7, 0.05, 4, 0.02), new THREE.MeshPhysicalMaterial({ color: 0xffffff, map: T.safeDoor('#8ea3c8'), metalness: 0.15, roughness: 0.35, clearcoat: 0.9 }), g, V(0, BY - 0.15, Dp / 2 + 0.02));
  door.geometry.groups.forEach(() => {}); // single material
  for (const y of [0.18, -0.18]) { mesh(new THREE.CylinderGeometry(0.035, 0.035, 0.14, 20), chrome(), g, V(-0.42, BY - 0.15 + y, Dp / 2 + 0.03)); }
  // combination dial: knurled chrome ring + printed face + gold knob
  const dg = new THREE.Group(); dg.position.set(-0.05, BY - 0.06, Dp / 2 + 0.06); g.add(dg);
  const ring = new THREE.CylinderGeometry(0.2, 0.2, 0.06, 120, 1); const rp = ring.attributes.position;
  for (let i = 0; i < rp.count; i++) { const a = Math.atan2(rp.getZ(i), rp.getX(i)); const k = 1 + (Math.sin(a * 60) > 0 ? 0.03 : 0); rp.setX(i, rp.getX(i) * k); rp.setZ(i, rp.getZ(i) * k); }
  ring.computeVertexNormals();
  mesh(ring, chrome(), dg, null, [Math.PI / 2, 0, 0]);
  mesh(new THREE.CircleGeometry(0.17, 64), new THREE.MeshPhysicalMaterial({ map: T.dialTex(), roughness: 0.3, clearcoat: 1 }), dg, V(0, 0, 0.032));
  mesh(new THREE.CylinderGeometry(0.06, 0.07, 0.07, 40), gold(), dg, V(0, 0, 0.06), [Math.PI / 2, 0, 0]);
  mesh(new THREE.ConeGeometry(0.02, 0.05, 3), new THREE.MeshStandardMaterial({ color: 0xff4d3d }), g, V(-0.05, BY + 0.165, Dp / 2 + 0.06));
  // spoked handle wheel
  const hw = new THREE.Group(); hw.position.set(0.22, BY - 0.33, Dp / 2 + 0.07); hw.rotation.z = 0.3; g.add(hw);
  mesh(new THREE.CylinderGeometry(0.04, 0.04, 0.08, 24), gold(), hw, null, [Math.PI / 2, 0, 0]);
  for (let i = 0; i < 3; i++) {
    const a = i / 3 * Math.PI * 2; const s = mesh(new THREE.CylinderGeometry(0.014, 0.014, 0.16, 12), gold(), hw, V(Math.cos(a) * 0.08, Math.sin(a) * 0.08, 0.02)); s.rotation.z = a - Math.PI / 2;
    mesh(new THREE.SphereGeometry(0.03, 16, 12), gold(), hw, V(Math.cos(a) * 0.17, Math.sin(a) * 0.17, 0.02));
  }
  // rivets round the front frame
  const rv = new THREE.InstancedMesh(new THREE.SphereGeometry(0.016, 10, 8), chrome(), 64); let k = 0; const mm = new THREE.Matrix4();
  for (let i = 0; i < 10; i++) for (const y of [BY + Ht / 2 - 0.1, BY - Ht / 2 + 0.1]) { mm.makeTranslation(-0.43 + i * 0.096, y, Dp / 2 + 0.005); rv.setMatrixAt(k++, mm); }
  for (let i = 1; i < 9; i++) for (const x of [-Wd / 2 + 0.06, Wd / 2 - 0.06]) { mm.makeTranslation(x, BY - Ht / 2 + 0.1 + i * 0.12, Dp / 2 + 0.005); rv.setMatrixAt(k++, mm); }
  rv.count = k; rv.castShadow = true; g.add(rv);
  // brass name plate on top + carry handle
  mesh(new THREE.TorusGeometry(0.13, 0.025, 12, 30, Math.PI), chrome(), g, V(0, BY + Ht / 2 + 0.02, 0));
  // mask on the flat front, eyes above the door
  mask(g, BY + 0.36, Dp / 2 + 0.005, 0.17, 0.1, { flat: true, band: false, irises: '#3a6ea8', lid: bodyMat, lidOpts: { lid: 0.3, slant: pose === 'chase' ? 0.32 : -0.1 }, zOff: 0.0 });
  mesh(new RoundedBoxGeometry(Wd + 0.025, 0.12, Dp + 0.025, 3, 0.04), cloth(INK, { sheenColor: new THREE.Color(0x5a6a9a) }), g, V(0, BY + 0.36, 0));
  const knot = mesh(new THREE.SphereGeometry(0.06, 16, 12), cloth(INK), g, V(0.3, BY + 0.36, -Dp / 2 - 0.04), null, [1.2, 0.9, 0.7]);
  const limb = vinyl(0x6c7fa3, { metalness: 0.3 });
  const run = pose === 'chase' ? 0.8 : 0;
  BOB = run ? 0.06 * Math.abs(Math.sin(PH)) : 0;
  legsAndShoes(g, { hipY: BY - Ht / 2 + 0.05, hipX: 0.26, mat: limb, upper: 0x24365e, accent: 0xffc733, run });
  armsAndGloves(g, { shoulderY: BY + 0.05, shoulderX: Wd / 2 + 0.02, mat: limb, pose: pose === 'chase' ? 'reach' : 'idle' });
  if (pose === 'chase') { g.rotation.set(0.18 + 0.03 * Math.sin(2 * PH), 0.07 * Math.sin(PH), 0.1 * Math.cos(PH)); g.position.y = BOB; }
  BOB = 0;
  shadowBlob(root, 0.75);
  return root;
}

// =========================================================== SACKETT
export function sackett(pose = 'idle') {
  const root = new THREE.Group(); const g = new THREE.Group(); root.add(g);
  const bt = T.burlap();
  const mat = new THREE.MeshPhysicalMaterial({ color: 0xd6b27a, map: bt.map, normalMap: bt.normalMap, normalScale: new THREE.Vector2(1.2, 1.2), roughness: 0.95, sheen: 0.6, sheenColor: new THREE.Color(0xfff0c8) });
  const sackR = (t) => Math.sin(Math.pow(t, 0.62) * Math.PI) * (0.6 - t * 0.36) + 0.06 * t;
  const prof = []; for (let i = 0; i <= 48; i++) { const t = i / 48; prof.push(new THREE.Vector2(Math.max(0.001, sackR(t)), t * 1.2)); }
  const lg = new THREE.LatheGeometry(prof, 96); const p = lg.attributes.position;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i); const a = Math.atan2(z, x); const n = (fbm(a * 2 + 5, y * 3, 3, 8, 3) - 0.5) * 0.08 + Math.sin(a * 9 + y * 4) * 0.008; const k = 1 + n; p.setX(i, x * k); p.setZ(i, z * k); }
  lg.computeVertexNormals();
  mesh(lg, mat, g, V(0, 0.32, 0));
  // gathered top with folds
  const tp = []; for (let i = 0; i <= 12; i++) { const t = i / 12; tp.push(new THREE.Vector2(0.11 + Math.pow(t, 1.6) * 0.2, t * 0.26)); }
  const tg = new THREE.LatheGeometry(tp, 96); const q = tg.attributes.position;
  for (let i = 0; i < q.count; i++) { const x = q.getX(i), y = q.getY(i), z = q.getZ(i); const a = Math.atan2(z, x); const k = 1 + Math.sin(a * 11) * 0.12 * (y / 0.26); q.setX(i, x * k); q.setZ(i, z * k); }
  tg.computeVertexNormals();
  const top = mesh(tg, mat.clone(), g, V(0, 1.5, 0)); top.material.side = THREE.DoubleSide;
  // rope tie with bow ends
  const ropeC = canvas(256, 32); const rc = ropeC.getContext('2d'); rc.fillStyle = '#a07842'; rc.fillRect(0, 0, 256, 32); for (let i = -4; i < 40; i++) { rc.strokeStyle = 'rgba(70,45,20,0.7)'; rc.lineWidth = 3; rc.beginPath(); rc.moveTo(i * 8, 0); rc.lineTo(i * 8 + 16, 32); rc.stroke(); }
  const ropeMat = new THREE.MeshStandardMaterial({ map: toTex(ropeC, { repeat: [6, 1] }), roughness: 0.9 });
  mesh(new THREE.TorusGeometry(0.125, 0.032, 14, 60), ropeMat, g, V(0, 1.52, 0), [Math.PI / 2, 0, 0]);
  for (const sx of [-1, 1]) mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([V(0.05 * sx, 1.52, 0.13), V(0.12 * sx, 1.44, 0.2), V(0.1 * sx, 1.3, 0.24)]), 16, 0.022, 8), ropeMat, g);
  mesh(new THREE.SphereGeometry(0.045, 14, 10), ropeMat, g, V(0, 1.52, 0.14));
  for (const sx of [-1, 1]) for (let k = 0; k < 6; k++) { const f = mesh(new THREE.CylinderGeometry(0.004, 0.002, 0.06, 4), ropeMat, g, V(0.1 * sx + rr(-0.012, 0.012), 1.275, 0.24 + rr(-0.012, 0.012))); f.rotation.set(rr(-0.5, 0.5), 0, rr(-0.5, 0.5)); }
  // bills poking out the top
  for (let i = 0; i < 5; i++) { const b = banknote(); b.position.set(rr(-0.08, 0.08), 1.78 + rr(0, 0.05), rr(-0.06, 0.06)); b.rotation.set(rr(-0.3, 0.3), rr(0, 3), Math.PI / 2 + rr(-0.5, 0.5)); g.add(b); }
  // printed $ stamp wrapped on the belly
  const sc = canvas(256, 256); const s2 = sc.getContext('2d'); s2.fillStyle = 'rgba(30,40,70,0.9)'; s2.font = 'bold 230px Georgia, serif'; s2.textAlign = 'center'; s2.fillText('$', 128, 210);
  s2.globalCompositeOperation = 'destination-out'; for (let i = 0; i < 900; i++) { s2.fillStyle = `rgba(0,0,0,${rr(0.2, 0.9)})`; s2.fillRect(rr(0, 256), rr(0, 256), rr(1, 5), rr(1, 4)); }
  const dg = new THREE.PlaneGeometry(0.34, 0.34, 16, 16); wrapCyl(dg, sackR((0.62 - 0.32) / 1.2) + 0.012);
  mesh(dg, new THREE.MeshStandardMaterial({ map: toTex(sc, { wrap: false }), transparent: true, roughness: 1, polygonOffset: true, polygonOffsetFactor: -4 }), g, V(0, 0.62, 0));
  // sewn patch
  const pc = canvas(128, 128); const p2 = pc.getContext('2d'); p2.fillStyle = '#7a5a8a'; p2.fillRect(0, 0, 128, 128); p2.strokeStyle = '#f5e6c0'; p2.setLineDash([8, 6]); p2.lineWidth = 5; p2.strokeRect(10, 10, 108, 108);
  const pg = new THREE.PlaneGeometry(0.16, 0.16, 6, 6); wrapCyl(pg, sackR((0.5 - 0.32) / 1.2) + 0.012);
  const pm = mesh(pg, new THREE.MeshStandardMaterial({ map: toTex(pc, { wrap: false }), roughness: 0.9, polygonOffset: true, polygonOffsetFactor: -4 }), g, V(0, 0.5, 0)); pm.rotation.y = 0.9;
  // mask + eyes
  mask(g, 1.0, sackR((1.0 - 0.32) / 1.2) * 1.04 + 0.01, 0.13, 0.09, { irises: '#2f7a4a', lid: mat, lidOpts: { lid: 0.31, slant: -0.12 } });
  const limb = vinyl(0xb48d55, { roughness: 0.75 });
  legsAndShoes(g, { hipY: 0.42, hipX: 0.2, mat: limb, upper: 0x2ec4a6, accent: 0xfff6e0 });
  armsAndGloves(g, { shoulderY: 0.8, shoulderX: sackR(0.4) - 0.02, mat: limb, pose: pose === 'wave' ? 'wave' : 'idle' });
  shadowBlob(root, 0.7);
  return root;
}

// =========================================================== CHING
export function ching(pose = 'idle') {
  const root = new THREE.Group(); const g = new THREE.Group(); root.add(g);
  const en = T.enamel();
  const red = new THREE.MeshPhysicalMaterial({ color: 0xe23b33, map: en.map, roughness: 0.32, roughnessMap: en.roughnessMap, clearcoat: 1, clearcoatRoughness: 0.08 });
  const G = gold();
  const BY = 0.55;
  mesh(new RoundedBoxGeometry(1.12, 0.52, 0.82, 5, 0.06), red, g, V(0, BY + 0.26, 0));
  for (const y of [BY + 0.03, BY + 0.5]) mesh(new RoundedBoxGeometry(1.15, 0.035, 0.85, 2, 0.012), G, g, V(0, y, 0));
  // drawer with handle + keyhole
  mesh(new RoundedBoxGeometry(0.95, 0.2, 0.04, 3, 0.015), red, g, V(0, BY + 0.16, 0.42));
  mesh(new THREE.TorusGeometry(0.07, 0.014, 10, 24, Math.PI), G, g, V(0, BY + 0.15, 0.45), [0, 0, Math.PI]);
  mesh(new THREE.CylinderGeometry(0.018, 0.018, 0.02, 16), new THREE.MeshStandardMaterial({ color: 0x111111 }), g, V(0.32, BY + 0.17, 0.445), [Math.PI / 2, 0, 0]);
  // sloped key deck with round typewriter keys
  const deck = new THREE.Group(); deck.position.set(0, BY + 0.6, 0.18); deck.rotation.x = 0.42; g.add(deck);
  mesh(new RoundedBoxGeometry(1.04, 0.1, 0.5, 3, 0.03), red, deck);
  const labels = [['1', '2', '5', '10', '25', '50'], ['$1', '$5', '$10', '$20', '$50', '$K'], ['NS', 'TX', 'CA', '+', '-', '=']];
  labels.forEach((row, r) => row.forEach((lab, c) => {
    const kx = -0.4 + c * 0.16, kz = 0.15 - r * 0.15;
    mesh(new THREE.CylinderGeometry(0.012, 0.012, 0.08, 8), chrome(), deck, V(kx, 0.07, kz));
    const cap = mesh(new THREE.CylinderGeometry(0.058, 0.058, 0.03, 32), [new THREE.MeshPhysicalMaterial({ color: 0xc9a43a, metalness: 1, roughness: 0.3 }), new THREE.MeshPhysicalMaterial({ map: T.keyTex(lab), roughness: 0.25, clearcoat: 1 }), G], deck, V(kx, 0.12 + (r === 1 && c === 3 ? -0.025 : 0), kz));
  }));
  // tower + display window with eyes behind glass
  mesh(new RoundedBoxGeometry(0.8, 0.5, 0.46, 5, 0.06), red, g, V(0, BY + 0.92, -0.16));
  const filig = (w, h, txt) => { const c = canvas(512, Math.round(512 * h / w)); const x = c.getContext('2d'); const H_ = c.height;
    x.fillStyle = '#c42a24'; x.fillRect(0, 0, 512, H_); x.strokeStyle = '#f2c35a'; x.lineWidth = 7; x.strokeRect(10, 10, 492, H_ - 20); x.lineWidth = 3; x.strokeRect(24, 24, 464, H_ - 48);
    x.lineWidth = 5; for (const [cx, cy, sx, sy] of [[40, 40, 1, 1], [472, 40, -1, 1], [40, H_ - 40, 1, -1], [472, H_ - 40, -1, -1]]) { x.beginPath(); x.moveTo(cx, cy); x.bezierCurveTo(cx + sx * 80, cy, cx + sx * 60, cy + sy * 50, cx + sx * 30, cy + sy * 30); x.bezierCurveTo(cx + sx * 10, cy + sy * 10, cx + sx * 40, cy + sy * 5, cx + sx * 45, cy + sy * 20); x.stroke(); }
    if (txt) { x.fillStyle = '#f2c35a'; x.font = 'bold 62px Georgia, serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(txt, 256, H_ / 2 + 4); }
    return new THREE.MeshPhysicalMaterial({ map: toTex(c, { wrap: false }), roughness: 0.3, clearcoat: 1, clearcoatRoughness: 0.1 }); };
  mesh(new THREE.PlaneGeometry(0.66, 0.36), filig(0.66, 0.36, 'AMOUNT  $0.00'), g, V(0, BY + 0.92, 0.072));
  for (const sx of [-1, 1]) { const sp = mesh(new THREE.PlaneGeometry(0.66, 0.36), filig(0.66, 0.36, ''), g, V(sx * 0.565, BY + 0.27, 0), [0, sx * Math.PI / 2, 0]); }
  mesh(new THREE.PlaneGeometry(0.3, 0.3), filig(0.3, 0.3, '$'), g, V(-0.405, BY + 0.92, -0.16), [0, -Math.PI / 2, 0]);
  const disp = new THREE.Group(); disp.position.set(0, BY + 1.33, -0.14); g.add(disp);
  mesh(new RoundedBoxGeometry(0.74, 0.36, 0.38, 5, 0.06), red, disp);
  mesh(new RoundedBoxGeometry(0.62, 0.24, 0.02, 3, 0.01), new THREE.MeshStandardMaterial({ color: 0x0d1530, roughness: 0.9 }), disp, V(0, 0, 0.19));
  mesh(new THREE.TorusGeometry(0.0, 0.0, 3, 3), G, disp);
  const frame = new THREE.Shape(); frame.moveTo(-0.35, -0.15); frame.lineTo(0.35, -0.15); frame.lineTo(0.35, 0.15); frame.lineTo(-0.35, 0.15); frame.lineTo(-0.35, -0.15);
  const fh = new THREE.Path(); fh.moveTo(-0.31, -0.12); fh.lineTo(0.31, -0.12); fh.lineTo(0.31, 0.12); fh.lineTo(-0.31, 0.12); fh.lineTo(-0.31, -0.12); frame.holes.push(fh);
  mesh(new THREE.ExtrudeGeometry(frame, { depth: 0.03, bevelEnabled: true, bevelSize: 0.01, bevelThickness: 0.01, bevelSegments: 2 }), G, disp, V(0, 0, 0.19));
  for (const sx of [-1, 1]) eye(disp, V(sx * 0.13, 0, 0.17), 0.085, '#2a7fbf', red, { lid: 0.3, slant: sx * 0.15 });
  mesh(new THREE.BoxGeometry(0.62, 0.055, 0.02), cloth(INK), disp, V(0, 0.1, 0.26));
  mesh(new THREE.PlaneGeometry(0.62, 0.24), new THREE.MeshPhysicalMaterial({ color: 0xffffff, transmission: 1, roughness: 0.02, thickness: 0.01, ior: 1.4, transparent: true, opacity: 0.25 }), disp, V(0, 0, 0.245));
  // crest on top
  const crest = new THREE.Shape(); crest.moveTo(-0.32, 0); crest.lineTo(0.32, 0); crest.bezierCurveTo(0.32, 0.12, 0.1, 0.12, 0, 0.2); crest.bezierCurveTo(-0.1, 0.12, -0.32, 0.12, -0.32, 0);
  mesh(new THREE.ExtrudeGeometry(crest, { depth: 0.04, bevelEnabled: true, bevelSize: 0.012, bevelThickness: 0.012, bevelSegments: 3 }), G, disp, V(0, 0.18, -0.02));
  const ct = new THREE.Mesh(new THREE.PlaneGeometry(0.42, 0.09), new THREE.MeshPhysicalMaterial({ map: T.ornate('CHING', '#ffe08a', '#7a1414', 512, 110), roughness: 0.4, clearcoat: 1 })); ct.position.set(0, 0.235, 0.035); disp.add(ct);
  mesh(new THREE.SphereGeometry(0.04, 16, 12), G, disp, V(0, 0.42, 0));
  // crank on the side
  const cr = new THREE.Group(); cr.position.set(0.6, BY + 0.62, 0.0); g.add(cr);
  mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.06, 24), G, cr, null, [0, 0, Math.PI / 2]);
  mesh(new RoundedBoxGeometry(0.04, 0.28, 0.04, 2, 0.015), G, cr, V(0.05, -0.1, 0.0), [0.6, 0, 0]);
  mesh(new THREE.CapsuleGeometry(0.03, 0.08, 6, 12), new THREE.MeshStandardMaterial({ color: 0x5b3a22, roughness: 0.6 }), cr, V(0.11, -0.2, 0.13), [0, 0, Math.PI / 2]);
  // receipt curling out of the tower side
  const rg = new THREE.PlaneGeometry(0.12, 0.9, 1, 40); const rp = rg.attributes.position;
  for (let i = 0; i < rp.count; i++) { const t = (0.45 - rp.getY(i)) / 0.9; const a = t * 5.5; const rad = 0.18 * (1 - t * 0.5); rp.setXYZ(i, rp.getX(i), -Math.sin(a) * rad - t * 0.25, Math.cos(a) * rad - rad + t * 0.05); }
  rg.computeVertexNormals();
  const rcv = canvas(64, 512); const r2 = rcv.getContext('2d'); r2.fillStyle = '#fbf8ef'; r2.fillRect(0, 0, 64, 512); r2.fillStyle = '#9a9aa8'; for (let y = 20; y < 500; y += 22) r2.fillRect(6, y, rr(20, 50), 4);
  mesh(rg, new THREE.MeshStandardMaterial({ map: toTex(rcv, { wrap: false }), side: THREE.DoubleSide, roughness: 0.8 }), g, V(-0.42, BY + 1.0, -0.1), [0, -Math.PI / 2, 0]);
  const limb = vinyl(0xc12d27);
  legsAndShoes(g, { hipY: BY + 0.04, hipX: 0.3, mat: limb, upper: 0xffc733, accent: 0x14213d });
  armsAndGloves(g, { shoulderY: BY + 0.36, shoulderX: 0.58, mat: limb, pose: pose === 'wave' ? 'wave' : 'idle' });
  shadowBlob(root, 0.8);
  return root;
}
