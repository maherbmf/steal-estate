// Cartoon Downtown: Gold Bar Blvd running beside the canal, toward the bank clock tower.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { Water } from 'three/addons/objects/Water.js';
import { Reflector } from 'three/addons/objects/Reflector.js';
import { rr, rnd, ri, pick, setSeed, canvas, toTex, fbm } from './util.js';
import * as T from './tex.js';
import { LightProbeGenerator } from 'three/addons/lights/LightProbeGenerator.js';
import * as C from './chars.js';
import { shop } from './shops.js';

export const MOOD = { rush: false };
const V = (x, y, z) => new THREE.Vector3(x, y, z);

export function skyMaterial() {
  return new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: { sunDir: { value: V(-0.55, 0.32, 0.25).normalize() }, rush: { value: MOOD.rush ? 1 : 0 } },
    vertexShader: `varying vec3 vP; void main(){ vP = normalize(position); gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
    fragmentShader: `varying vec3 vP; uniform vec3 sunDir; uniform float rush;
      void main(){ float h = clamp(vP.y,0.,1.);
        vec3 top = mix(vec3(0.20,0.45,0.85), vec3(0.16,0.13,0.36), rush);
        vec3 mid = mix(vec3(0.52,0.74,0.96), vec3(0.78,0.40,0.45), rush);
        vec3 hor = mix(vec3(1.0,0.88,0.70), vec3(1.0,0.62,0.34), rush);
        vec3 c = mix(hor, mid, smoothstep(0.0,0.22,h)); c = mix(c, top, smoothstep(0.22,0.85,h));
        float s = max(dot(normalize(vP), sunDir),0.); c += vec3(1.0,0.8,0.5)*pow(s,12.)*0.5 + vec3(1.,.92,.75)*pow(s,900.)*4.;
        if (vP.y < 0.) c = mix(hor, vec3(0.5,0.47,0.38), clamp(-vP.y*4.,0.,1.));
        gl_FragColor = vec4(c,1.); }`
  });
}

// ---------------------------------------------------------------- batching: merge many small static parts per material
class Batch {
  constructor() { this.g = new Map(); this.m = new Map(); }
  add(key, mat, geo, matrix) {
    let gg = geo.index ? geo.toNonIndexed() : geo.clone();
    const keep = key.startsWith('int') ? ['position', 'normal', 'uv', 'seed', 'wsz'] : ['position', 'normal', 'uv'];
    for (const k of Object.keys(gg.attributes)) if (!keep.includes(k)) gg.deleteAttribute(k);
    if (!gg.attributes.uv) gg.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(gg.attributes.position.count * 2), 2));
    gg.applyMatrix4(matrix);
    if (!this.g.has(key)) { this.g.set(key, []); this.m.set(key, mat); }
    this.g.get(key).push(gg);
  }
  flush(scene, cast = true) {
    for (const [k, list] of this.g) {
      for (let i = 0; i < list.length; i += 400) {
        const m = new THREE.Mesh(mergeGeometries(list.slice(i, i + 400)), this.m.get(k));
        m.castShadow = cast; m.receiveShadow = true; scene.add(m);
      }
    }
    this.g.clear();
  }
}
const B = new Batch();
const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _e = new THREE.Euler(), _s = new THREE.Vector3();
function place(parentMatrix, x, y, z, rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1) {
  _e.set(rx, ry, rz); _q.setFromEuler(_e); _s.set(sx, sy, sz);
  return new THREE.Matrix4().multiplyMatrices(parentMatrix, _m.compose(V(x, y, z), _q, _s));
}

// ---------------------------------------------------------------- materials (shared)
function interiorMaterial() {
  return new THREE.ShaderMaterial({
    uniforms: { rush: { value: MOOD.rush ? 1 : 0 }, hor: { value: new THREE.Color(MOOD.rush ? 0xffa070 : 0xffe6c4) }, top: { value: new THREE.Color(MOOD.rush ? 0x403070 : 0x7fb0e8) } },
    vertexShader: `attribute float seed; attribute vec3 wsz; varying vec2 vUv; varying vec3 vW; varying vec3 vN; varying float vSeed; varying vec3 vSz;
      void main(){ vUv=uv; vec4 w=modelMatrix*vec4(position,1.); vW=w.xyz; vN=normalize(mat3(modelMatrix)*normal); vSeed=seed; vSz=wsz; gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: `uniform float rush; uniform vec3 hor; uniform vec3 top; varying vec2 vUv; varying vec3 vW; varying vec3 vN; varying float vSeed; varying vec3 vSz;
      float h1(float x){ return fract(sin(x*91.7+7.3)*43758.5453); }
      void main(){
        vec3 N=normalize(vN); if(abs(N.y)>0.5){ gl_FragColor=vec4(0.08,0.08,0.1,1.); return; }
        vec3 up=vec3(0.,1.,0.); vec3 T=normalize(cross(up,N)); vec3 Vd=normalize(vW-cameraPosition);
        vec3 room=vec3(vSz.x*3.6, vSz.y+1.15, min(vSz.z,1.9)); vec3 rn=vec3(dot(Vd,T),dot(Vd,up),dot(Vd,N))/room; vec2 uu=clamp(vUv,0.001,0.999); vec3 p=vec3(0.5+(uu.x-0.5)*vSz.x/room.x, (0.8+uu.y*vSz.y)/room.y, 0.);
        float tx = rn.x>0. ? (1.-p.x)/rn.x : -p.x/min(rn.x,-1e-4);
        float ty = rn.y>0. ? (1.-p.y)/rn.y : -p.y/min(rn.y,-1e-4);
        float tz = -1./min(rn.z,-1e-4);
        float t=min(min(tx,ty),tz); vec3 h=p+rn*t; float s=vSeed;
        vec3 pal[5]; pal[0]=vec3(0.85,0.62,0.45); pal[1]=vec3(0.55,0.68,0.62); pal[2]=vec3(0.82,0.78,0.62); pal[3]=vec3(0.6,0.55,0.75); pal[4]=vec3(0.86,0.5,0.45);
        int pi=int(h1(s)*4.99); vec3 wall=pal[0]; for(int i=0;i<5;i++) if(i==pi) wall=pal[i];
        
        vec3 c;
        if(t==tz){ c=wall;
          vec2 q=h.xy; float a=h1(s+2.)*0.3;
          if(q.x>0.3+a*0.3&&q.x<0.62+a*0.3&&q.y>0.5&&q.y<0.76){ float e=min(min(q.x-0.3-a*0.3,0.62+a*0.3-q.x),min(q.y-0.5,0.76-q.y)); c= e<0.025? vec3(0.75,0.55,0.2): mix(vec3(0.3,0.5,0.7),vec3(0.9,0.75,0.4),q.y-0.5+h1(s+5.)*0.4); }
          if(q.y<0.3&&q.x>0.12&&q.x<0.88){ c = h1(s+3.)>0.5? vec3(0.55,0.2,0.18): vec3(0.25,0.35,0.55); if(q.y>0.24) c*=0.8; }
          if(q.x>0.8&&q.x<0.92&&q.y<0.6){ c=vec3(0.45,0.3,0.18); if(fract(q.y*6.)<0.12) c=vec3(0.7,0.45,0.3); }
        } else if(t==ty){ c = rn.y<0. ? vec3(0.42,0.27,0.16)*(0.82+0.18*step(0.5,fract(h.x*7.))) : vec3(0.6,0.56,0.5)*(0.7+0.3*step(0.08,fract(h.z*3.))); if(rn.y<0. && length((h.xz-vec2(0.5,-0.45))*vec2(1.,1.4))<0.28) c=mix(c,vec3(0.6,0.15,0.15),0.85); }
        else { c=wall*0.8; float zz=-h.z, yy=h.y; float sd=h1(s+(h.x>0.5?7.:9.));
          if(yy<0.33) c*=0.75; if(abs(yy-0.33)<0.012) c=vec3(0.9,0.86,0.78);
          if(step(0.5,fract(zz*9.+0.25))>0.5 && yy>0.33 && sd>0.5) c*=0.9;
          if(sd<0.4 && zz>0.25 && zz<0.62 && yy>0.48 && yy<0.78){ float e=min(min(zz-0.25,0.62-zz),min(yy-0.48,0.78-yy)); c= e<0.02? vec3(0.8,0.6,0.25): mix(vec3(0.85,0.55,0.35),vec3(0.3,0.45,0.6),yy*1.6-0.8); }
          else if(sd>0.7 && zz>0.4 && zz<0.75 && yy<0.72){ c=vec3(0.35,0.22,0.13); if(abs(zz-0.575)>0.14 || yy>0.66) c*=1.3; if(yy<0.66 && abs(zz-0.4)<0.02) c=vec3(0.9,0.86,0.78); }
          else if(sd>=0.4 && sd<=0.7 && zz>0.15 && zz<0.55 && yy<0.62 && yy>0.0){ c=vec3(0.45,0.3,0.18); if(fract(yy*5.)<0.14) c=vec3(0.6,0.42,0.26); else if(yy>0.06) { float b=h1(floor(zz*40.)+s); c=mix(vec3(0.7,0.2,0.2),vec3(0.2,0.4,0.6),b)*(0.6+0.4*b); if(fract(zz*40.)<0.15) c*=0.5; } }
        }
        float d=-h.z; c*=mix(1.0,0.45,d); c*=mix(0.55,1.0,smoothstep(0.0,0.25,h.y))*mix(1.0,0.7,smoothstep(0.7,1.0,h.y));
        float lit = rush>0.5 ? step(0.38,h1(s+4.)) : step(0.9,h1(s+4.));
        float glow=exp(-length((h-vec3(0.5,0.95,-0.5))*vec3(1.,1.6,1.))*2.6);
        vec3 L = lit>0.5 ? vec3(1.0,0.7,0.4)*(1.0+2.2*glow)*(rush>0.5?1.5:1.0) : vec3(0.085,0.08,0.075)*(1.+1.6*glow);
        if(lit<0.5 && rush<0.5 && t==ty && rn.y<0.){ vec2 sp=h.xz-vec2(0.45,-0.25); if(abs(sp.x)<0.18&&abs(sp.y)<0.18) L*=4.0; }
        c*=L;
        vec3 R=reflect(Vd,N); float fr=0.03+0.45*pow(1.-abs(dot(Vd,N)),5.);
        vec3 sky=mix(hor*0.8,top,clamp(R.y*1.6+0.35,0.,1.)); if(R.y<-0.05) sky=vec3(0.18,0.16,0.14);
        c=mix(c,sky*0.8,fr*(lit>0.5?0.5:1.0));
        c=pow(c,vec3(1.0));
        gl_FragColor=vec4(c,1.);
      }`
  });
}
function interiorGeo(ww, wh, depth = 2.6) {
  const g = new THREE.BoxGeometry(ww, wh, 0.04).toNonIndexed(); const n = g.attributes.position.count; const sd = rr(0, 100);
  g.setAttribute('seed', new THREE.Float32BufferAttribute(new Float32Array(n).fill(sd), 1));
  const wz = new Float32Array(n * 3); for (let i = 0; i < n; i++) { wz[i * 3] = ww; wz[i * 3 + 1] = wh; wz[i * 3 + 2] = depth; }
  g.setAttribute('wsz', new THREE.Float32BufferAttribute(wz, 3)); return g;
}
let MAT;
function materials() {
  const pl = T.plaster(); const st = T.stone([1, 1]); const st6 = T.stone([6, 1]);
  const mk = (o) => new THREE.MeshStandardMaterial({ roughness: 0.85, ...o });
  MAT = {
    plaster: (c) => { const m = pl.map.clone(), n = pl.normalMap.clone(); const ox = rnd(), fl = rnd() < 0.5 ? -1 : 1; for (const t of [m, n]) { t.offset.set(ox, 0); t.repeat.set(fl * rr(0.8, 1.1), 1); t.needsUpdate = true; }
      return mk({ color: new THREE.Color(c).offsetHSL(rr(-0.01, 0.01), rr(-0.05, 0.03), rr(-0.03, 0.02)), map: m, normalMap: n, normalScale: new THREE.Vector2(0.6, 0.6), roughness: 0.92 }); },
    interior: interiorMaterial(),
    trim: mk({ color: 0xf8eedb, roughness: 0.7 }),
    stone: mk({ color: 0xe6dccb, map: st.map, normalMap: st.normalMap, roughness: 0.9 }),
    stoneLong: mk({ color: 0xe6dccb, map: st6.map, normalMap: st6.normalMap, roughness: 0.9 }),
    glass: new THREE.MeshPhysicalMaterial({ color: 0x1e3550, roughness: 0.04, metalness: 0.1, clearcoat: 1, envMapIntensity: 1.6 }),
    glassLit: new THREE.MeshPhysicalMaterial({ color: 0x3a2a1a, roughness: 0.05, emissive: 0xffb256, emissiveIntensity: 1.6, clearcoat: 1 }),
    iron: new THREE.MeshStandardMaterial({ color: 0x1f2633, roughness: 0.45, metalness: 0.6 }),
    gold: new THREE.MeshStandardMaterial({ color: 0xf2c35a, roughness: 0.28, metalness: 1 }),
    copper: new THREE.MeshStandardMaterial({ color: 0x6aa391, roughness: 0.5, metalness: 0.5 }),
    roofUnder: mk({ color: 0x5a2a1e }),
    brick: mk({ color: 0xffffff, ...T.brick() }),
    terracotta: mk({ color: 0xc8643c, roughness: 0.8 }),
    wood: (c) => mk({ color: c, ...T.wood(28, 10, 75, 5), roughness: 0.75 }),
    shutter: (c) => mk({ color: c, ...T.shutter(), roughness: 0.6 }),
    door: (c) => mk({ color: c, ...T.doorTex(), roughness: 0.55 }),
    leafBox: mk({ color: 0x6b4a2e, ...T.wood(25, 40, 35, 4) }),
    dark: mk({ color: 0x1b1f2a }),
    chrome: new THREE.MeshStandardMaterial({ color: 0xe0e0e0, roughness: 0.2, metalness: 1 }),
    curtain: (c) => new THREE.MeshPhysicalMaterial({ color: c, roughness: 0.9, sheen: 1, sheenColor: new THREE.Color(0xffffff) }),
    lampGlass: new THREE.MeshStandardMaterial({ color: 0xfff3d0, emissive: 0xffc46a, emissiveIntensity: MOOD.rush ? 6 : 1.2, roughness: 0.2 }),
  };
}

// ---------------------------------------------------------------- instanced pools
class Pool {
  constructor(geo, mat, max, { cast = true, color = false } = {}) { this.im = new THREE.InstancedMesh(geo, mat, max); this.n = 0; this.cast = cast; this.color = color; }
  push(matrix, col) { if (this.n >= this.im.count) return; this.im.setMatrixAt(this.n, matrix); if (col) this.im.setColorAt(this.n, col); this.n++; }
  done(scene) { this.im.count = this.n; this.im.castShadow = this.cast; this.im.receiveShadow = true; this.im.instanceMatrix.needsUpdate = true; if (this.im.instanceColor) this.im.instanceColor.needsUpdate = true; scene.add(this.im); }
}
let P_;
function pools() {
  const tileGeo = new THREE.CylinderGeometry(0.11, 0.11, 0.42, 10, 1, true, 0, Math.PI); tileGeo.rotateX(Math.PI / 2); tileGeo.rotateZ(Math.PI); tileGeo.scale(1, 0.55, 1);
  const tt = T.tile();
  P_ = {
    tiles: new Pool(tileGeo, new THREE.MeshStandardMaterial({ color: 0xffffff, map: tt.map, normalMap: tt.normalMap, roughness: 0.75, side: THREE.DoubleSide }), 26000),
    dentil: new Pool(new THREE.BoxGeometry(0.09, 0.12, 0.1), MAT.trim, 3000),
    flower: new Pool(new THREE.IcosahedronGeometry(0.06, 1), new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.6 }), 12000, { cast: false }),
    rivet: new Pool(new THREE.SphereGeometry(0.03, 8, 6), MAT.iron, 3000, { cast: false }),
    baluster: new Pool(new THREE.CylinderGeometry(0.018, 0.018, 0.8, 8), MAT.iron, 3000),
    cobble: null,
  };
}

// ---------------------------------------------------------------- leaf crowns (merged cards with spherical normals)
const leafMats = {};
function leafMat(hue) {
  if (leafMats[hue]) return leafMats[hue];
  const lt = T.leaves(hue);
  const m = new THREE.MeshStandardMaterial({ map: lt.map, normalMap: lt.normalMap, alphaTest: 0.45, side: THREE.DoubleSide, roughness: 0.8, vertexColors: true });
  const d = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map: lt.map, alphaTest: 0.45 });
  return (leafMats[hue] = { m, d });
}
function crown(center, rx, ry, rz, n, size, hue = 0.27, tint = [0.85, 1.15]) {
  const pos = [], nor = [], uv = [], col = [], idx = [];
  for (let i = 0; i < n; i++) {
    // points biased to the surface of the ellipsoid
    let x, y, z; do { x = rr(-1, 1); y = rr(-1, 1); z = rr(-1, 1); } while (x * x + y * y + z * z > 1);
    const r = Math.pow(x * x + y * y + z * z, 0.5); const k = 0.55 + 0.45 * Math.pow(r, 0.4) / Math.max(r, 1e-3);
    x *= k; y *= k; z *= k;
    const p = V(center.x + x * rx, center.y + y * ry, center.z + z * rz);
    const nrm = V(x / rx, y / ry, z / rz).normalize().lerp(V(0, 1, 0), 0.25).normalize();
    const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(rr(0, 6.28), rr(0, 6.28), rr(0, 6.28)));
    const s = size * rr(0.75, 1.25);
    const shade = rr(...tint) * (0.65 + 0.35 * (y * 0.5 + 0.5));
    const base = pos.length / 3;
    for (const [a, b] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) {
      const v = V(a * s / 2, b * s / 2, 0).applyQuaternion(q).add(p);
      pos.push(v.x, v.y, v.z); nor.push(nrm.x, nrm.y, nrm.z); uv.push((a + 1) / 2, (b + 1) / 2); col.push(shade, shade, shade * 0.95);
    }
    idx.push(base, base + 1, base + 2, base, base + 2, base + 3);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.setIndex(idx);
  const lm = leafMat(hue);
  const m = new THREE.Mesh(g, lm.m); m.customDepthMaterial = lm.d; m.castShadow = true; m.receiveShadow = true;
  return m;
}

// ---------------------------------------------------------------- buildings
// local frame: facade on +Z at z = d/2, width along X. `face` rotates it onto the street.
function building(scene, o) {
  const { x, z, w = 6.4, d = 6, floors = 3, color, shutterCol = 0x2e7d6b, ground = 'door', awning = null, sign = null, flag = null, balcony = false, ivy = false, rotY, plaque = null, lit = 0.25, roofTint = 0 } = o;
  const G0 = 3.3, FH = 2.75, H = G0 + (floors - 1) * FH + 0.4;
  const M0 = new THREE.Matrix4().compose(V(x, 0, z), new THREE.Quaternion().setFromAxisAngle(V(0, 1, 0), rotY), V(1, 1, 1));
  const at = (...a) => place(M0, ...a);
  const F = d / 2; // facade z
  const pmat = MAT.plaster(color);
  const body = new THREE.Mesh(new THREE.BoxGeometry(w, H, d), pmat); body.applyMatrix4(at(0, H / 2, 0)); body.castShadow = body.receiveShadow = true; scene.add(body);
  // plinth, quoins, string courses, cornice
  B.add('stone', MAT.stone, new THREE.BoxGeometry(w + 0.12, 0.85, d + 0.12), at(0, 0.425, 0));
  for (const sx of [-1, 1]) for (let y = 0.85, i = 0; y < H - 0.5; y += 0.36, i++) {
    const qw = i % 2 ? 0.5 : 0.34;
    B.add('trim', MAT.trim, new RoundedBoxGeometry(qw, 0.32, 0.08, 1, 0.02), at(sx * (w / 2 - qw / 2 + 0.03), y + 0.16, F + 0.03));
    B.add('trim', MAT.trim, new RoundedBoxGeometry(0.08, 0.32, qw, 1, 0.02), at(sx * (w / 2 + 0.03), y + 0.16, F - qw / 2 + 0.03));
  }
  for (let f = 1; f < floors; f++) B.add('trim', MAT.trim, new RoundedBoxGeometry(w + 0.16, 0.16, 0.16, 1, 0.03), at(0, G0 + (f - 1) * FH - 0.05, F + 0.04));
  B.add('trim', MAT.trim, new RoundedBoxGeometry(w + 0.3, 0.2, d + 0.3, 1, 0.04), at(0, H - 0.1, 0));
  B.add('trim', MAT.trim, new RoundedBoxGeometry(w + 0.5, 0.16, d + 0.5, 1, 0.04), at(0, H + 0.12, 0));
  for (let i = 0; i < Math.floor((w + 0.2) / 0.2); i++) P_.dentil.push(at(-w / 2 - 0.05 + i * 0.2 + 0.1, H - 0.27, F + 0.08));
  // roof: gable along X with barrel tiles
  const RISE = 2.1, RUN = d / 2 + 0.45, slope = Math.atan2(RISE, RUN), L = Math.hypot(RISE, RUN);
  const roofY = H + 0.2;
  for (const s of [-1, 1]) {
    const pm = place(M0, 0, roofY + RISE / 2, s * RUN / 2, s * slope, 0, 0);
    B.add('roofUnder', MAT.roofUnder, new THREE.BoxGeometry(w + 0.7, 0.06, L), pm);
    const cols = Math.floor((w + 0.6) / 0.2), rows = Math.floor(L / 0.34);
    const base = new THREE.Color().setHSL(0.03 + roofTint, 0.55, 0.45);
    for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) {
      const lx = -w / 2 - 0.3 + c * 0.2 + 0.1, lz = -L / 2 + r * 0.34 + 0.2;
      const m = new THREE.Matrix4().multiplyMatrices(pm, new THREE.Matrix4().compose(V(lx, 0.04 + (c % 2) * 0.0, lz * s), new THREE.Quaternion().setFromEuler(new THREE.Euler(0, s < 0 ? Math.PI : 0, (c % 2) ? Math.PI : 0)), V(1, c % 2 ? 0.6 : 1, 1)));
      const cc = base.clone().offsetHSL(rr(-0.012, 0.012), rr(-0.08, 0.05), rr(-0.08, 0.06)); if (rnd() < (r < 3 ? 0.14 : 0.05)) cc.lerp(new THREE.Color(0x6a7a3a), rr(0.3, 0.6));
      P_.tiles.push(m, cc);
    }
  }
  for (let i = 0; i < (w + 0.6) / 0.38; i++) B.add('terracotta', MAT.terracotta, new THREE.CylinderGeometry(0.13, 0.13, 0.4, 10, 1, true, 0, Math.PI).rotateZ(Math.PI / 2).rotateY(Math.PI / 2).rotateX(0), at(-w / 2 - 0.2 + i * 0.38, roofY + RISE + 0.02, 0, 0, Math.PI / 2, 0));
  // gable end walls
  const gs = new THREE.Shape(); gs.moveTo(-RUN + 0.3, 0); gs.lineTo(0, RISE - 0.05); gs.lineTo(RUN - 0.3, 0); gs.lineTo(-RUN + 0.3, 0);
  for (const sx of [-1, 1]) B.add('gable' + color, pmat, new THREE.ExtrudeGeometry(gs, { depth: 0.2, bevelEnabled: false }), at(sx * (w / 2 - 0.1) - 0.1, roofY - 0.02, 0, 0, Math.PI / 2, 0));
  // chimneys
  for (const cx of [w * 0.28, -w * 0.3].slice(0, 1 + (w > 6 ? 1 : 0))) {
    const ch = H + RISE * 0.9;
    B.add('brick', MAT.brick, new THREE.BoxGeometry(0.7, 2.0, 0.7), at(cx, ch, -0.8));
    B.add('trim', MAT.trim, new RoundedBoxGeometry(0.86, 0.14, 0.86, 1, 0.03), at(cx, ch + 1.05, -0.8));
    for (const px of [-0.15, 0.17]) B.add('terracotta', MAT.terracotta, new THREE.CylinderGeometry(0.09, 0.12, 0.38, 12), at(cx + px, ch + 1.3, -0.8));
  }
  // gutter + downpipe
  B.add('copper', MAT.copper, new THREE.CylinderGeometry(0.08, 0.08, w + 0.5, 10, 1, true, 0, Math.PI).rotateZ(Math.PI / 2), at(0, H + 0.24, F + 0.42, 0, 0, 0));
  B.add('copper', MAT.copper, new THREE.CylinderGeometry(0.055, 0.055, H, 10), at(w / 2 - 0.45, H / 2, F + 0.1));
  for (let y = 1.2; y < H; y += 2.2) B.add('copper', MAT.copper, new THREE.TorusGeometry(0.07, 0.015, 6, 14), at(w / 2 - 0.45, y, F + 0.1, Math.PI / 2, 0, 0));
  // windows
  const nb = Math.max(2, Math.round(w / 2.15)); const bayX = (i) => (i - (nb - 1) / 2) * (w / nb);
  const shM = MAT.shutter(shutterCol);
  const window_ = (wx, wy, ww, wh, { shutters = true, box = true, pedi = false, curtain = null, open = 1, arch = false } = {}) => {
    const z = F;
    const lit_ = false;
    B.add('interior', MAT.interior, interiorGeo(ww, wh), at(wx, wy, z + 0.01));
    if (arch) {
      const ar = new THREE.Shape(); ar.absarc(0, 0, ww / 2, 0, Math.PI, false); ar.lineTo(ww / 2, 0);
      B.add('glass', MAT.glass, new THREE.ShapeGeometry(ar, 16), at(wx, wy + wh / 2, z + 0.03));
      const ring = new THREE.Shape(); ring.absarc(0, 0, ww / 2 + 0.13, 0, Math.PI, false); ring.lineTo(-ww / 2, 0); ring.absarc(0, 0, ww / 2, Math.PI, 0, true); ring.lineTo(ww / 2 + 0.13, 0);
      B.add('trim', MAT.trim, new THREE.ExtrudeGeometry(ring, { depth: 0.12, bevelEnabled: false, curveSegments: 18 }), at(wx, wy + wh / 2, z));
      B.add('trim', MAT.trim, new THREE.BoxGeometry(0.16, 0.24, 0.16), at(wx, wy + wh / 2 + ww / 2 + 0.06, z + 0.07));
    }
    if (curtain !== null && !lit_) {
      const cm = MAT.curtain(curtain);
      for (const sx of [-1, 1]) B.add('curt' + curtain, cm, new THREE.PlaneGeometry(ww * rr(0.22, 0.3), wh * 0.92, 6, 1).translate(0, 0, 0), at(wx + sx * ww * 0.36, wy, z + 0.035));
      B.add('curt' + curtain, cm, new THREE.PlaneGeometry(ww, wh * 0.14), at(wx, wy + wh * 0.42, z + 0.036));
    }
    const fr = 0.085;
    B.add('trim', MAT.trim, new THREE.BoxGeometry(ww + fr * 2, fr, 0.12), at(wx, wy + wh / 2 + fr / 2, z + 0.05));
    B.add('trim', MAT.trim, new THREE.BoxGeometry(ww + fr * 2, fr, 0.12), at(wx, wy - wh / 2 - fr / 2, z + 0.05));
    for (const sx of [-1, 1]) B.add('trim', MAT.trim, new THREE.BoxGeometry(fr, wh, 0.12), at(wx + sx * (ww / 2 + fr / 2), wy, z + 0.05));
    B.add('trim', MAT.trim, new THREE.BoxGeometry(0.035, wh, 0.05), at(wx, wy, z + 0.04));
    for (const t of [0.33, 0.66]) B.add('trim', MAT.trim, new THREE.BoxGeometry(ww, 0.035, 0.05), at(wx, wy - wh / 2 + wh * t, z + 0.04));
    // sill with brackets
    B.add('trim', MAT.trim, new RoundedBoxGeometry(ww + 0.36, 0.09, 0.26, 1, 0.03), at(wx, wy - wh / 2 - 0.12, z + 0.12));
    for (const sx of [-1, 1]) B.add('trim', MAT.trim, new THREE.BoxGeometry(0.08, 0.16, 0.14), at(wx + sx * (ww / 2), wy - wh / 2 - 0.24, z + 0.07));
    // lintel / pediment + keystone
    if (arch) { /* arch trim drawn above */ } else if (pedi) {
      const ps = new THREE.Shape(); ps.moveTo(-ww / 2 - 0.25, 0); ps.lineTo(0, 0.38); ps.lineTo(ww / 2 + 0.25, 0); ps.lineTo(-ww / 2 - 0.25, 0);
      B.add('trim', MAT.trim, new THREE.ExtrudeGeometry(ps, { depth: 0.14, bevelEnabled: true, bevelSize: 0.02, bevelThickness: 0.02, bevelSegments: 1 }), at(wx, wy + wh / 2 + 0.16, z + 0.0));
    } else {
      B.add('trim', MAT.trim, new RoundedBoxGeometry(ww + 0.34, 0.14, 0.16, 1, 0.03), at(wx, wy + wh / 2 + 0.17, z + 0.07));
      B.add('trim', MAT.trim, new THREE.BoxGeometry(0.16, 0.22, 0.18), at(wx, wy + wh / 2 + 0.17, z + 0.08));
    }
    if (shutters) for (const sx of [-1, 1]) {
      const a = sx * (Math.PI - open * rr(0.05, 0.35));
      const hx = wx + sx * (ww / 2 + fr);
      const m = new THREE.Matrix4().multiplyMatrices(at(hx, wy, z + 0.08, 0, a, 0), new THREE.Matrix4().makeTranslation(sx * 0 + (-ww / 4), 0, 0));
      // shutter pivots at hinge: geometry offset so it swings from the frame edge
      const geo = new THREE.BoxGeometry(ww / 2, wh + 0.05, 0.04); geo.translate(-ww / 4 * sx * -1 * -1, 0, 0);
      const mm = at(hx, wy, z + 0.08, 0, sx > 0 ? -Math.PI + open * rr(0.08, 0.4) : Math.PI - open * rr(0.08, 0.4), 0);
      const g2 = new THREE.BoxGeometry(ww / 2, wh + 0.05, 0.04); g2.translate(-ww / 4, 0, 0); if (sx < 0) g2.rotateY(Math.PI);
      B.add('sh' + shutterCol, shM, g2, mm);
    }
    if (box) {
      B.add('leafBox', MAT.leafBox, new RoundedBoxGeometry(ww + 0.1, 0.22, 0.26, 1, 0.03), at(wx, wy - wh / 2 - 0.0, z + 0.3));
      scene.add(Object.assign(crown(new THREE.Vector3().setFromMatrixPosition(at(wx, wy - wh / 2 + 0.15, z + 0.32)), (ww + 0.1) / 2, 0.16, 0.16, 70, 0.16, 0.28), {}));
      const fc = [new THREE.Color(0xff4f7a), new THREE.Color(0xffd23f), new THREE.Color(0xffffff), new THREE.Color(0xff8a3d), new THREE.Color(0xb48cff)];
      const fcol = pick(fc);
      for (let i = 0; i < 16; i++) P_.flower.push(at(wx + rr(-ww / 2, ww / 2), wy - wh / 2 + rr(0.14, 0.3), z + 0.3 + rr(-0.1, 0.16)), rnd() < 0.75 ? fcol : pick(fc));
    }
  };
  // upper floors
  for (let f = 1; f < floors; f++) {
    const wy = G0 + (f - 1) * FH + 1.25;
    for (let i = 0; i < nb; i++) {
      const isBal = balcony && f === 1 && i === Math.floor(nb / 2);
      window_(bayX(i), wy + (isBal ? -0.25 : 0), 0.92, isBal ? 2.0 : (o.arched && f === 1 ? 1.3 : 1.5), { pedi: f === 1, arch: !!o.arched && f === 1 && !isBal, box: !isBal && rnd() < 0.8, curtain: rnd() < 0.6 ? pick([0xfff3d6, 0xf2c6c6, 0xd6e8f7, 0xfff3d6]) : null, shutters: !isBal });
      if (isBal) {
        const bx = bayX(i), by = G0 + (f - 1) * FH + 0.12;
        B.add('stone', MAT.stone, new RoundedBoxGeometry(1.9, 0.14, 0.75, 1, 0.04), at(bx, by, F + 0.37));
        for (const sx of [-1, 0, 1]) B.add('trim', MAT.trim, new THREE.BoxGeometry(0.12, 0.3, 0.5), at(bx + sx * 0.75, by - 0.2, F + 0.25));
        B.add('iron', MAT.iron, new THREE.BoxGeometry(1.9, 0.05, 0.05), at(bx, by + 0.9, F + 0.72));
        for (const sx of [-1, 1]) B.add('iron', MAT.iron, new THREE.BoxGeometry(0.05, 0.05, 0.7), at(bx + sx * 0.93, by + 0.9, F + 0.37));
        for (let k = 0; k < 17; k++) P_.baluster.push(at(bx - 0.9 + k * 0.1125, by + 0.48, F + 0.72));
        for (let k = 0; k < 6; k++) P_.baluster.push(at(bx + (k < 3 ? -0.93 : 0.93), by + 0.48, F + 0.12 + (k % 3) * 0.2));
        for (const px of [-0.6, 0.6]) {
          B.add('terracotta', MAT.terracotta, new THREE.CylinderGeometry(0.16, 0.11, 0.28, 16), at(bx + px, by + 0.21, F + 0.5));
          scene.add(crown(new THREE.Vector3().setFromMatrixPosition(at(bx + px, by + 0.5, F + 0.5)), 0.24, 0.24, 0.24, 60, 0.15, 0.3));
          for (let k = 0; k < 10; k++) P_.flower.push(at(bx + px + rr(-0.2, 0.2), by + rr(0.45, 0.7), F + 0.5 + rr(-0.2, 0.2)), new THREE.Color(0xff3d6e));
        }
      }
    }
  }
  // ground floor
  if (ground === 'shop') {
    const sw = w * 0.62, sx0 = -w * 0.12;
    window_(sx0, 1.85, sw, 1.9, { shutters: false, box: false, curtain: null });
    B.add('wood' + shutterCol, MAT.wood(shutterCol), new THREE.BoxGeometry(sw + 0.4, 0.75, 0.16), at(sx0, 0.55, F + 0.08));
    B.add('wood' + shutterCol, MAT.wood(shutterCol), new THREE.BoxGeometry(sw + 0.5, 0.5, 0.2), at(sx0, 3.15, F + 0.1));
    const dx = w / 2 - 1.0;
    B.add('door' + shutterCol, MAT.door(shutterCol), new THREE.BoxGeometry(1.1, 2.3, 0.08), at(dx, 1.15 + 0.15, F + 0.02));
    B.add('trim', MAT.trim, new THREE.BoxGeometry(1.36, 0.14, 0.14), at(dx, 2.6, F + 0.06));
    for (const s of [-1, 1]) B.add('trim', MAT.trim, new THREE.BoxGeometry(0.12, 2.45, 0.12), at(dx + s * 0.62, 1.3, F + 0.05));
    B.add('stone', MAT.stone, new THREE.BoxGeometry(1.5, 0.16, 0.45), at(dx, 0.08, F + 0.22));
    B.add('gold', MAT.gold, new THREE.SphereGeometry(0.05, 12, 8), at(dx - 0.38, 1.2, F + 0.09));
  } else {
    const dx = bayX(Math.floor(nb / 2));
    B.add('door' + shutterCol, MAT.door(shutterCol), new THREE.BoxGeometry(1.2, 2.4, 0.08), at(dx, 1.35, F + 0.02));
    const ar = new THREE.Shape(); ar.absarc(0, 0, 0.6, 0, Math.PI, false); ar.lineTo(0.6, 0);
    B.add('glass', MAT.glass, new THREE.ShapeGeometry(ar, 16), at(dx, 2.58, F + 0.03));
    const arc = new THREE.Shape(); arc.absarc(0, 0, 0.76, 0, Math.PI, false); arc.lineTo(-0.6, 0); arc.absarc(0, 0, 0.6, Math.PI, 0, true); arc.lineTo(0.76, 0);
    B.add('trim', MAT.trim, new THREE.ExtrudeGeometry(arc, { depth: 0.12, bevelEnabled: false, curveSegments: 20 }), at(dx, 2.56, F));
    B.add('trim', MAT.trim, new THREE.BoxGeometry(0.22, 0.3, 0.16), at(dx, 3.25, F + 0.06));
    for (const s of [-1, 1]) B.add('trim', MAT.trim, new THREE.BoxGeometry(0.16, 2.5, 0.12), at(dx + s * 0.68, 1.3, F + 0.05));
    B.add('stone', MAT.stone, new THREE.BoxGeometry(1.7, 0.18, 0.5), at(dx, 0.09, F + 0.25));
    B.add('stone', MAT.stone, new THREE.BoxGeometry(1.5, 0.18, 0.3), at(dx, 0.27, F + 0.15));
    B.add('gold', MAT.gold, new THREE.SphereGeometry(0.055, 12, 8), at(dx + 0.4, 1.3, F + 0.1));
    B.add('gold', MAT.gold, new THREE.TorusGeometry(0.08, 0.018, 8, 20), at(dx, 1.75, F + 0.1));
    for (let i = 0; i < nb; i++) if (Math.abs(bayX(i) - dx) > 0.5) window_(bayX(i), 1.8, 0.92, 1.5, { box: true, curtain: rnd() < 0.5 ? 0xfff3d6 : null });
    // wall lanterns either side of the door
    for (const s of [-1, 1]) lantern(scene, at(dx + s * 1.05, 2.35, F + 0.05), 0.55);
  }
  if (awning) {
    const at_ = awning; const aw = ground === 'shop' ? w * 0.7 : 1.8, ax = ground === 'shop' ? -w * 0.12 : bayX(Math.floor(nb / 2));
    const geo = new THREE.PlaneGeometry(aw, 1.6, 16, 10); const p = geo.attributes.position;
    for (let i = 0; i < p.count; i++) { const u = p.getX(i) / aw + 0.5, v = p.getY(i) / 1.6 + 0.5; const sag = Math.sin(u * Math.PI * 8) * 0.0 + Math.sin(u * Math.PI) * 0.0; p.setXYZ(i, p.getX(i), -0.0, 0); p.setY(i, (v - 0.5) * 1.6); }
    // shape: slope from wall down and out, last 18% hangs as valance
    for (let i = 0; i < p.count; i++) { const v = p.getY(i) / 1.6 + 0.5; const t = 1 - v; const out = Math.min(t, 0.82) * 1.45; const down = Math.min(t, 0.82) * 0.75 + Math.max(0, t - 0.82) * 1.6; const bulge = Math.sin(Math.min(t / 0.82, 1) * Math.PI) * 0.06; p.setY(i, -down + bulge); p.setZ(i, out); }
    geo.computeVertexNormals();
    const m = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ map: T.awning(...at_), side: THREE.DoubleSide, roughness: 0.85, alphaTest: 0.5 }));
    m.applyMatrix4(at(ax, 3.55, F + 0.02)); m.castShadow = m.receiveShadow = true; m.customDepthMaterial = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map: m.material.map, alphaTest: 0.5 }); scene.add(m);
    for (const s of [-1, 1]) B.add('iron', MAT.iron, new THREE.CylinderGeometry(0.02, 0.02, 1.7, 6), at(ax + s * (aw / 2 - 0.05), 3.15, F + 0.6, 1.08, 0, 0));
  }
  if (sign) {
    const sm = at(w / 2 - 0.3, 4.0, F + 0.05);
    B.add('iron', MAT.iron, new THREE.BoxGeometry(0.05, 0.05, 1.3), place(sm, 0, 0.45, 0.65));
    B.add('iron', MAT.iron, new THREE.TorusGeometry(0.2, 0.02, 6, 20, Math.PI * 1.5), place(sm, 0, 0.18, 0.25, 0, Math.PI / 2, 0));
    const sg = new THREE.Mesh(new RoundedBoxGeometry(0.06, 0.62, 1.05, 2, 0.02), [MAT.trim, MAT.trim, MAT.trim, MAT.trim, MAT.trim, MAT.trim]);
    const tx = T.shopSign(...sign); const face = new THREE.MeshStandardMaterial({ map: tx, roughness: 0.5 });
    sg.material = [face, face, MAT.trim, MAT.trim, MAT.trim, MAT.trim];
    sg.applyMatrix4(place(sm, 0, 0.05, 0.75)); sg.castShadow = true; scene.add(sg);
  }
  if (flag) {
    const fm = at(-w / 2 + 0.7, G0 + 1.9, F + 0.05, -0.75, 0, 0);
    B.add('trim', MAT.trim, new THREE.CylinderGeometry(0.03, 0.03, 2.2, 8), place(fm, 0, 1.1, 0));
    B.add('gold', MAT.gold, new THREE.SphereGeometry(0.06, 10, 8), place(fm, 0, 2.22, 0));
    const fg = new THREE.PlaneGeometry(1.3, 0.85, 14, 6); const p = fg.attributes.position;
    for (let i = 0; i < p.count; i++) { const px = p.getX(i) + 0.65; p.setZ(i, Math.sin(px * 4.5 + p.getY(i)) * 0.09 * px); p.setY(i, p.getY(i) - px * 0.12); }
    fg.computeVertexNormals();
    const fc = canvas(256, 170); const fx = fc.getContext('2d'); fx.fillStyle = flag; fx.fillRect(0, 0, 256, 170); fx.fillStyle = '#fffbf0'; fx.beginPath(); fx.moveTo(98, 98); fx.lineTo(128, 58); fx.lineTo(158, 98); fx.fill(); fx.fillRect(106, 98, 44, 36);
    const fmesh = new THREE.Mesh(fg, new THREE.MeshPhysicalMaterial({ map: toTex(fc, { wrap: false }), side: THREE.DoubleSide, roughness: 0.8, sheen: 0.6 }));
    fmesh.applyMatrix4(place(fm, 0, 1.75, 0, Math.PI / 2 + 0.75, 0, -Math.PI / 2)); fmesh.position.add(new THREE.Vector3(0, 0, 0)); fmesh.castShadow = true; scene.add(fmesh);
    fmesh.geometry.translate(0.65, 0, 0);
  }
  if (plaque) {
    const pm = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 0.375), new THREE.MeshStandardMaterial({ map: T.plate(...plaque), roughness: 0.5 }));
    pm.applyMatrix4(at(-w / 2 + 1.25, 3.0, F + 0.03)); scene.add(pm);
  }
  if (o.turret) {
    const tx = w / 2 - 0.2, tz = F - 0.5, r = 1.15, th = H - G0 + 0.6;
    const tm = MAT.plaster(color);
    B.add('turret' + color, tm, new THREE.CylinderGeometry(r, r, th, 32), at(tx, G0 + th / 2, tz));
    B.add('trim', MAT.trim, new THREE.CylinderGeometry(r + 0.12, r + 0.02, 0.5, 32), at(tx, G0 - 0.1, tz));
    for (let f = 1; f < floors; f++) B.add('trim', MAT.trim, new THREE.CylinderGeometry(r + 0.07, r + 0.07, 0.14, 32), at(tx, G0 + (f - 1) * FH - 0.05, tz));
    B.add('trim', MAT.trim, new THREE.CylinderGeometry(r + 0.18, r + 0.18, 0.22, 32), at(tx, G0 + th, tz));
    for (let f = 1; f < floors; f++) for (const a of [-0.9, 0, 0.9]) {
      const wm = at(tx, G0 + (f - 1) * FH + 1.25, tz, 0, a + 0.75, 0);
      B.add('interior', MAT.interior, interiorGeo(0.6, 1.3, 1.6), place(wm, 0, 0, r + 0.0));
      B.add('trim', MAT.trim, new THREE.BoxGeometry(0.76, 0.1, 0.14), place(wm, 0, -0.7, r + 0.04));
      B.add('trim', MAT.trim, new THREE.BoxGeometry(0.76, 0.12, 0.14), place(wm, 0, 0.71, r + 0.04));
    }
    const cone = new THREE.Mesh(new THREE.ConeGeometry(r + 0.35, 3.0, 32, 6), new THREE.MeshStandardMaterial({ color: 0xc8563a, roughness: 0.75, map: T.tile().map.clone(), normalMap: T.tile().normalMap.clone() }));
    cone.material.map.repeat.set(10, 5); cone.material.normalMap.repeat.set(10, 5); cone.material.map.needsUpdate = cone.material.normalMap.needsUpdate = true;
    cone.applyMatrix4(at(tx, G0 + th + 1.6, tz)); cone.castShadow = cone.receiveShadow = true; scene.add(cone);
    B.add('gold', MAT.gold, new THREE.SphereGeometry(0.14, 12, 8), at(tx, G0 + th + 3.2, tz));
    B.add('gold', MAT.gold, new THREE.CylinderGeometry(0.03, 0.03, 0.8, 6), at(tx, G0 + th + 3.5, tz));
  }
  if (w > 6.2 && !o.turret) { // dormer on the front slope
    const dx = -w * 0.18, u = 0.42, dz = RUN * (1 - u) - 0.3, dy = roofY + RISE * u;
    B.add('dorm' + color, pmat, new THREE.BoxGeometry(1.3, 1.5, 1.6), at(dx, dy + 0.45, dz - 0.5));
    B.add('interior', MAT.interior, interiorGeo(0.7, 0.9, 1.2), at(dx, dy + 0.5, dz + 0.32));
    B.add('trim', MAT.trim, new THREE.BoxGeometry(0.9, 0.1, 0.12), at(dx, dy + 1.0, dz + 0.34)); B.add('trim', MAT.trim, new THREE.BoxGeometry(0.9, 0.1, 0.14), at(dx, dy + 0.02, dz + 0.36));
    const dg = new THREE.Shape(); dg.moveTo(-0.85, 0); dg.lineTo(0, 0.75); dg.lineTo(0.85, 0); dg.lineTo(-0.85, 0);
    B.add('terracotta', MAT.terracotta, new THREE.ExtrudeGeometry(dg, { depth: 1.9, bevelEnabled: false }), at(dx, dy + 1.2, dz + 0.45, 0, Math.PI, 0));
  }
  if (lit !== 0 && rnd() < 0.5) for (let k = 0; k < ri(1, 3); k++) RIDGE.push([new THREE.Vector3().setFromMatrixPosition(at(rr(-w / 2 + 0.6, w / 2 - 0.6), roofY + RISE + 0.17, 0)), rotY + (rnd() < 0.5 ? 0 : Math.PI) + rr(-0.3, 0.3)]);
  if (rnd() < 0.45) { // TV antenna
    const ax = w * 0.28, ay = H + RISE * 0.9 + 1.2;
    B.add('iron', MAT.iron, new THREE.CylinderGeometry(0.02, 0.02, 1.6, 6), at(ax, ay + 0.8, -0.8));
    for (let k = 0; k < 3; k++) B.add('iron', MAT.iron, new THREE.CylinderGeometry(0.012, 0.012, 0.9 - k * 0.2, 5), at(ax, ay + 1.1 + k * 0.22, -0.8, Math.PI / 2, rnd() * 0.3, 0));
  }
  if (o.posters) for (const [px, kind] of o.posters) {
    const pm = new THREE.Mesh(new THREE.PlaneGeometry(0.55, 0.77, 4, 4), new THREE.MeshStandardMaterial({ map: T.poster(kind), roughness: 0.9 }));
    const pp = pm.geometry.attributes.position; for (let i = 0; i < pp.count; i++) if (pp.getY(i) < -0.3 && pp.getX(i) > 0.2) pp.setZ(i, 0.06); pm.geometry.computeVertexNormals();
    pm.applyMatrix4(at(px, 1.6, F + 0.015, 0, 0, rr(-0.06, 0.06))); pm.receiveShadow = true; scene.add(pm);
  }
  if (ground !== 'shop' && lit !== 0) { // pots by the door
    const dx = bayX(Math.floor(nb / 2));
    for (const sgn of [-1, 1]) {
      B.add('terracotta', MAT.terracotta, new THREE.CylinderGeometry(0.22, 0.15, 0.42, 16), at(dx + sgn * 1.0, 0.21, F + 0.4));
      scene.add(crown(new THREE.Vector3().setFromMatrixPosition(at(dx + sgn * 1.0, 0.7, F + 0.4)), 0.3, 0.38, 0.3, 90, 0.18, 0.3));
    }
  }
  if (ivy) scene.add(crown(new THREE.Vector3().setFromMatrixPosition(at(w / 2 - 0.9, 1.6, F + 0.12)), 0.9, 1.7, 0.12, 420, 0.22, 0.29, [0.7, 1.0]));
}

// ---------------------------------------------------------------- lantern (wall or post top)
function lantern(scene, matrix, s = 1) {
  const L = (geo, mat, x, y, z, rx = 0, ry = 0, rz = 0) => B.add(mat === MAT.lampGlass ? 'lampGlass' : (mat === MAT.gold ? 'gold' : 'iron'), mat, geo, new THREE.Matrix4().multiplyMatrices(matrix, place(new THREE.Matrix4(), x * s, y * s, z * s, rx, ry, rz, s, s, s)));
  L(new THREE.BoxGeometry(0.06, 0.06, 0.4), MAT.iron, 0, 0.35, 0.2);
  L(new THREE.CylinderGeometry(0.17, 0.12, 0.05, 6), MAT.iron, 0, -0.05, 0.4);
  L(new THREE.CylinderGeometry(0.15, 0.11, 0.42, 6), MAT.lampGlass, 0, 0.18, 0.4);
  for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2 + Math.PI / 6; L(new THREE.BoxGeometry(0.02, 0.44, 0.02), MAT.iron, Math.cos(a) * 0.14, 0.18, 0.4 + Math.sin(a) * 0.14); }
  L(new THREE.ConeGeometry(0.21, 0.2, 6), MAT.iron, 0, 0.49, 0.4);
  L(new THREE.SphereGeometry(0.04, 8, 6), MAT.gold, 0, 0.62, 0.4);
  if (MOOD.rush) {
    const pl = new THREE.PointLight(0xffb05a, 3.5 * s, 7, 1.6); pl.position.setFromMatrixPosition(new THREE.Matrix4().multiplyMatrices(matrix, new THREE.Matrix4().makeTranslation(0, 0.18 * s, 0.4 * s))); scene.add(pl); }
}
let _halo; function haloTex() { if (_halo) return _halo; const c = canvas(128, 128); const x = c.getContext('2d'); const g = x.createRadialGradient(64, 64, 0, 64, 64, 64); g.addColorStop(0, 'rgba(255,220,160,1)'); g.addColorStop(0.25, 'rgba(255,190,110,0.5)'); g.addColorStop(1, 'rgba(255,150,60,0)'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); return (_halo = toTex(c, { wrap: false })); }
function lampPost(scene, x, z, ry = 0) {
  const M0 = place(new THREE.Matrix4(), x, 0, z, 0, ry, 0);
  const prof = [[0.2, 0], [0.2, 0.15], [0.14, 0.22], [0.14, 0.5], [0.09, 0.6], [0.075, 0.7]].map(([a, b]) => new THREE.Vector2(a, b));
  B.add('iron', MAT.iron, new THREE.LatheGeometry(prof, 16), M0);
  B.add('iron', MAT.iron, new THREE.CylinderGeometry(0.06, 0.075, 3.6, 16), place(M0, 0, 2.5, 0));
  for (const y of [1.0, 4.25]) B.add('gold', MAT.gold, new THREE.TorusGeometry(0.08, 0.02, 8, 16), place(M0, 0, y, 0, Math.PI / 2, 0, 0));
  B.add('iron', MAT.iron, new THREE.TorusGeometry(0.25, 0.025, 8, 20, Math.PI), place(M0, 0.25, 4.2, 0, 0, 0, 0));
  lantern(scene, place(M0, 0, 4.35, -0.4), 1.0);
  // hanging basket
  B.add('iron', MAT.iron, new THREE.BoxGeometry(0.03, 0.03, 0.7), place(M0, 0, 3.4, -0.35));
  B.add('leafBox', MAT.leafBox, new THREE.SphereGeometry(0.25, 16, 8, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), place(M0, 0, 3.05, -0.65));
  const c = new THREE.Vector3().setFromMatrixPosition(place(M0, 0, 3.05, -0.65));
  scene.add(crown(c, 0.34, 0.22, 0.34, 120, 0.17, 0.28));
  for (let k = 0; k < 26; k++) P_.flower.push(place(M0, rr(-0.3, 0.3), 3.0 + rr(-0.15, 0.15), -0.65 + rr(-0.3, 0.3)), new THREE.Color(pick([0xff3d6e, 0xb48cff, 0xffffff])));
}

// ---------------------------------------------------------------- vegetation
function tree(scene, x, z, s = 1, hue = 0.27) {
  const bark = new THREE.MeshStandardMaterial({ color: 0x6e4f36, roughness: 0.95, ...T.wood(25, 25, 32, 9) });
  const M0 = place(new THREE.Matrix4(), x, 0, z, 0, rr(0, 6), 0, s, s, s);
  B.add('bark', bark, new THREE.CylinderGeometry(0.13, 0.24, 2.8, 12), place(M0, 0, 1.4, 0));
  const crowns = [];
  for (let i = 0; i < 4; i++) {
    const a = i / 4 * Math.PI * 2 + rr(-0.3, 0.3), len = rr(1.1, 1.6), tilt = rr(0.5, 0.8);
    const dir = V(Math.cos(a) * Math.sin(tilt), Math.cos(tilt), Math.sin(a) * Math.sin(tilt));
    const q = new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), dir);
    const mid = V(0, 2.6, 0).add(dir.clone().multiplyScalar(len / 2));
    const m = new THREE.Matrix4().multiplyMatrices(M0, new THREE.Matrix4().compose(mid, q, V(1, 1, 1)));
    B.add('bark', bark, new THREE.CylinderGeometry(0.05, 0.1, len, 8), m);
    crowns.push(V(0, 2.6, 0).add(dir.clone().multiplyScalar(len)));
  }
  crowns.push(V(0, 4.2, 0));
  for (const c of crowns) {
    const wp = c.clone().applyMatrix4(M0);
    scene.add(crown(wp, 1.05 * s, 0.85 * s, 1.05 * s, 260, 0.62 * s, hue));
  }
}
function sunflowers(scene, spots) {
  // one detailed flower, instanced per part
  const head = new THREE.CylinderGeometry(0.17, 0.15, 0.07, 28); head.rotateX(Math.PI / 2);
  const hp = head.attributes.position; for (let i = 0; i < hp.count; i++) { const z = hp.getZ(i); if (z > 0) { const r = Math.hypot(hp.getX(i), hp.getY(i)); hp.setZ(i, z + (0.17 - r) * 0.18); } }
  head.computeVertexNormals();
  const petals = []; for (let ring = 0; ring < 2; ring++) for (let i = 0; i < 21; i++) {
    const g = new THREE.PlaneGeometry(0.075, 0.2, 2, 6); const p = g.attributes.position;
    for (let k = 0; k < p.count; k++) { const y = p.getY(k) + 0.1; const w = Math.sin(Math.min(1, y / 0.2) * Math.PI) * 0.9 + 0.1; p.setX(k, p.getX(k) * w); p.setZ(k, -Math.pow(y, 2) * (1.2 + ring * 0.8) + Math.abs(p.getX(k)) * 0.3); p.setY(k, y + 0.13); }
    g.rotateZ(i / 21 * Math.PI * 2 + ring * 0.15); g.translate(0, 0, 0.01 - ring * 0.012); petals.push(g);
  }
  const petalG = mergeGeometries(petals.map(g => g.toNonIndexed()));
  const leafs = []; for (let i = 0; i < 3; i++) {
    const g = new THREE.PlaneGeometry(0.28, 0.32, 4, 6); const p = g.attributes.position;
    for (let k = 0; k < p.count; k++) { const y = p.getY(k) + 0.16; const w = Math.sin(Math.min(1, y / 0.32) * Math.PI * 0.95 + 0.15); p.setX(k, p.getX(k) * w); p.setZ(k, -Math.abs(p.getX(k)) * 0.5 + y * y * 0.8); p.setY(k, y); }
    g.rotateX(-1.0); g.rotateY(i * 2.3); g.translate(0, 0.35 + i * 0.28, 0); leafs.push(g.toNonIndexed());
  }
  const leafG = mergeGeometries(leafs);
  const stemG = new THREE.CylinderGeometry(0.025, 0.035, 1, 6); stemG.translate(0, 0.5, 0);
  const st = T.seedHead();
  const mats = {
    head: [new THREE.MeshStandardMaterial({ color: 0x5f8a2e, roughness: 0.85 }), new THREE.MeshStandardMaterial({ map: st.map, normalMap: st.normalMap, roughness: 0.9 }), new THREE.MeshStandardMaterial({ color: 0x4f7a26, roughness: 0.85 })],
    petal: new THREE.MeshStandardMaterial({ color: 0xffc21a, roughness: 0.65, side: THREE.DoubleSide, emissive: 0x3a2000 }),
    leaf: new THREE.MeshStandardMaterial({ color: 0x9cc070, map: T.sunLeaf().map, normalMap: T.sunLeaf().normalMap, roughness: 0.7, side: THREE.DoubleSide }),
    stem: new THREE.MeshStandardMaterial({ color: 0x4e8a2c, roughness: 0.85 }),
  };
  const N = spots.length;
  const im = { head: new THREE.InstancedMesh(head, mats.head, N), petal: new THREE.InstancedMesh(petalG, mats.petal, N), leaf: new THREE.InstancedMesh(leafG, mats.leaf, N), stem: new THREE.InstancedMesh(stemG, mats.stem, N) };
  spots.forEach(([x, z, h, face], i) => {
    const away = rnd() < 0.13, droop = rnd() < 0.14;
    const yaw = (face ?? 0) + rr(-0.6, 0.6) + (away ? Math.PI : 0), nod = droop ? rr(0.85, 1.25) : rr(0.1, 0.45);
    const top = V(x + rr(-0.05, 0.05), h, z + rr(-0.05, 0.05));
    const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(nod, yaw, rr(-0.15, 0.15), 'YXZ'));
    const sc = rr(0.85, 1.2) * (droop ? 0.92 : 1); if (droop) top.y -= 0.08;
    im.head.setMatrixAt(i, new THREE.Matrix4().compose(top, q, V(sc, sc, sc)));
    im.petal.setMatrixAt(i, new THREE.Matrix4().compose(top.clone().add(V(0, 0, 0)), q, V(sc, sc, sc)));
    im.stem.setMatrixAt(i, new THREE.Matrix4().compose(V(x, 0, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rr(-0.05, 0.05), 0, rr(-0.05, 0.05))), V(1, h - 0.05, 1)));
    im.leaf.setMatrixAt(i, new THREE.Matrix4().compose(V(x, 0, z), new THREE.Quaternion().setFromAxisAngle(V(0, 1, 0), rr(0, 6)), V(1, h / 1.4, 1)));
    im.petal.setColorAt(i, droop ? new THREE.Color().setHSL(rr(0.09, 0.11), 0.85, rr(0.42, 0.5)) : new THREE.Color().setHSL(rr(0.11, 0.135), 1, rr(0.5, 0.58)));
  });
  for (const k in im) { im[k].castShadow = true; im[k].receiveShadow = true; scene.add(im[k]); }
}
function grassField(scene, areas, count, y0 = 0) {
  const g = new THREE.PlaneGeometry(0.034, 0.42, 1, 5); const p = g.attributes.position; const cols = [];
  for (let i = 0; i < p.count; i++) { const y = p.getY(i) + 0.21; const t = y / 0.42; p.setX(i, p.getX(i) * (1 - t * 0.95)); p.setZ(i, t * t * 0.14); p.setY(i, y); const c = 0.4 + t * 0.5; cols.push(c, c, c); }
  g.setAttribute('color', new THREE.Float32BufferAttribute(cols, 3)); g.computeVertexNormals();
  const mat = new THREE.MeshStandardMaterial({ color: 0xffffff, vertexColors: true, side: THREE.DoubleSide, roughness: 0.8 });
  const im = new THREE.InstancedMesh(g, mat, count);
  let k = 0; const tot = areas.reduce((a, r) => a + (r[1] - r[0]) * (r[3] - r[2]), 0);
  for (const [x0, x1, z0, z1] of areas) {
    const n = Math.round(count * (x1 - x0) * (z1 - z0) / tot);
    for (let i = 0; i < n && k < count; i++) {
      const m = new THREE.Matrix4().compose(V(rr(x0, x1), y0, rr(z0, z1)), new THREE.Quaternion().setFromEuler(new THREE.Euler(rr(-0.25, 0.25), rr(0, 6.28), rr(-0.25, 0.25))), V(1, rr(0.6, 1.5), 1));
      im.setMatrixAt(k, m); im.setColorAt(k, new THREE.Color().setHSL(rr(0.2, 0.29), rr(0.55, 0.75), rr(0.22, 0.36))); k++;
    }
  }
  im.count = k; im.receiveShadow = true; scene.add(im);
}

// ---------------------------------------------------------------- props
function bench(x, z, ry) {
  const M0 = place(new THREE.Matrix4(), x, 0, z, 0, ry, 0); const wd = MAT.wood(0x9a6a3e);
  for (let i = 0; i < 3; i++) B.add('benchwood', wd, new RoundedBoxGeometry(1.7, 0.05, 0.12, 1, 0.02), place(M0, 0, 0.46, -0.15 + i * 0.15));
  for (let i = 0; i < 2; i++) B.add('benchwood', wd, new RoundedBoxGeometry(1.7, 0.12, 0.05, 1, 0.02), place(M0, 0, 0.66 + i * 0.16, -0.27, -0.2, 0, 0));
  for (const s of [-0.75, 0.75]) { B.add('iron', MAT.iron, new THREE.BoxGeometry(0.06, 0.46, 0.06), place(M0, s, 0.23, 0.15)); B.add('iron', MAT.iron, new THREE.BoxGeometry(0.06, 0.95, 0.06), place(M0, s, 0.45, -0.25, -0.15, 0, 0)); B.add('iron', MAT.iron, new THREE.TorusGeometry(0.15, 0.025, 6, 16, Math.PI), place(M0, s, 0.62, 0.0, 0, Math.PI / 2, 0)); }
}
function barrel(x, z, s = 1) {
  const prof = []; for (let i = 0; i <= 12; i++) { const t = i / 12; prof.push(new THREE.Vector2(0.3 + Math.sin(t * Math.PI) * 0.06, t * 0.85)); }
  B.add('barrel', new THREE.MeshStandardMaterial({ color: 0xb07a46, roughness: 0.8, ...T.wood(28, 45, 45, 16) }), new THREE.LatheGeometry(prof, 24), place(new THREE.Matrix4(), x, 0, z, 0, rr(0, 6), 0, s, s, s));
  for (const t of [0.12, 0.5, 0.88]) B.add('iron', MAT.iron, new THREE.TorusGeometry(0.3 + Math.sin(t * Math.PI) * 0.06 + 0.01, 0.018, 6, 24), place(new THREE.Matrix4(), x, t * 0.85 * s, z, Math.PI / 2, 0, 0, s, s, s));
  B.add('barrel', MAT.leafBox, new THREE.CylinderGeometry(0.29, 0.29, 0.02, 24), place(new THREE.Matrix4(), x, 0.845 * s, z, 0, 0, 0, s, s, s));
}
function crate(x, y, z, ry, s = 0.6, fruit = null) {
  const wd = new THREE.MeshStandardMaterial({ color: 0xd9b07a, roughness: 0.85, ...T.wood(32, 40, 62, 4) });
  B.add('crate', wd, new RoundedBoxGeometry(s, s * 0.6, s * 0.75, 1, 0.015), place(new THREE.Matrix4(), x, y + s * 0.3, z, 0, ry, 0));
  if (fruit) {
    const geo = new THREE.SphereGeometry(0.055, 12, 8);
    for (let i = 0; i < 26; i++) B.add('fruit' + fruit, new THREE.MeshPhysicalMaterial({ color: fruit, roughness: 0.4, clearcoat: 0.5 }), geo, place(new THREE.Matrix4(), x + rr(-s * 0.4, s * 0.4), y + s * 0.6 + rr(-0.03, 0.06), z + rr(-s * 0.3, s * 0.3)));
  }
}
function railing(x, z0, z1) {
  for (let z = z0; z < z1; z += 1.6) { B.add('iron', MAT.iron, new THREE.CylinderGeometry(0.035, 0.045, 1.0, 8), place(new THREE.Matrix4(), x, 0.5, z)); B.add('gold', MAT.gold, new THREE.SphereGeometry(0.05, 10, 8), place(new THREE.Matrix4(), x, 1.03, z)); }
  for (const y of [0.95, 0.5]) B.add('iron', MAT.iron, new THREE.CylinderGeometry(0.022, 0.022, z1 - z0, 8), place(new THREE.Matrix4(), x, y, (z0 + z1) / 2, Math.PI / 2, 0, 0));
  for (let z = z0; z < z1; z += 0.2) P_.baluster.push(place(new THREE.Matrix4(), x, 0.72, z, 0, 0, 0, 1, 0.55, 1));
}
function bunting(a, b, sag, n, colors) {
  const mid = a.clone().lerp(b, 0.5); mid.y -= sag; const c = new THREE.QuadraticBezierCurve3(a, mid, b);
  B.add('rope', new THREE.MeshStandardMaterial({ color: 0x3a3a3a, roughness: 0.9 }), new THREE.TubeGeometry(c, 40, 0.012, 5), new THREE.Matrix4());
  const tri = new THREE.BufferGeometry().setFromPoints([V(-0.17, 0, 0), V(0.17, 0, 0), V(0, -0.36, 0.02)]); tri.computeVertexNormals();
  tri.setAttribute('uv', new THREE.Float32BufferAttribute([0, 0, 1, 0, 0.5, 1], 2));
  const dir = b.clone().sub(a); const yaw = Math.atan2(-dir.z, dir.x);
  for (let i = 1; i < n; i++) { const p = c.getPoint(i / n); const col = colors[i % colors.length]; B.add('flag' + col, new THREE.MeshPhysicalMaterial({ color: col, side: THREE.DoubleSide, roughness: 0.8, sheen: 0.5 }), tri, place(new THREE.Matrix4(), p.x, p.y, p.z, rr(-0.15, 0.15), yaw, 0)); }
}
function laundry(a, b, sag) {
  const mid = a.clone().lerp(b, 0.5); mid.y -= sag; const c = new THREE.QuadraticBezierCurve3(a, mid, b);
  B.add('rope', new THREE.MeshStandardMaterial({ color: 0x3a3a3a, roughness: 0.9 }), new THREE.TubeGeometry(c, 60, 0.014, 5), new THREE.Matrix4());
  const dir = b.clone().sub(a); const yaw = Math.atan2(-dir.z, dir.x);
  const shirt = new THREE.Shape(); shirt.moveTo(-0.2, 0); shirt.lineTo(-0.38, -0.12); shirt.lineTo(-0.3, -0.25); shirt.lineTo(-0.2, -0.2); shirt.lineTo(-0.2, -0.62); shirt.lineTo(0.2, -0.62); shirt.lineTo(0.2, -0.2); shirt.lineTo(0.3, -0.25); shirt.lineTo(0.38, -0.12); shirt.lineTo(0.2, 0); shirt.lineTo(0.08, 0); shirt.lineTo(0, -0.06); shirt.lineTo(-0.08, 0);
  const pants = new THREE.Shape(); pants.moveTo(-0.2, 0); pants.lineTo(0.2, 0); pants.lineTo(0.22, -0.7); pants.lineTo(0.04, -0.7); pants.lineTo(0, -0.25); pants.lineTo(-0.04, -0.7); pants.lineTo(-0.22, -0.7);
  const sock = new THREE.Shape(); sock.moveTo(-0.05, 0); sock.lineTo(0.05, 0); sock.lineTo(0.05, -0.22); sock.lineTo(0.14, -0.27); sock.lineTo(0.12, -0.33); sock.lineTo(-0.05, -0.3);
  const items = [[shirt, 0xf4f1e8], [pants, 0x3b5f9a], [shirt, 0xff6b5a], [sock, 0xffc733], [sock, 0xffc733], [shirt, 0x2ec4a6], [pants, 0x9a6a3e], [shirt, 0xffffff], [shirt, 0x7b61ff]];
  items.forEach(([s, col], i) => {
    const t = 0.15 + i * 0.08; const p = c.getPoint(t);
    const geo = new THREE.ShapeGeometry(s, 4); const pp = geo.attributes.position; for (let k = 0; k < pp.count; k++) pp.setZ(k, Math.sin(pp.getX(k) * 9 + i) * 0.03 + pp.getY(k) * 0.08);
    geo.computeVertexNormals();
    B.add('cloth' + col, new THREE.MeshPhysicalMaterial({ color: col, side: THREE.DoubleSide, roughness: 0.9, sheen: 0.7 }), geo, place(new THREE.Matrix4(), p.x, p.y + 0.02, p.z, rr(-0.1, 0.1), yaw, rr(-0.05, 0.05)));
    B.add('gold', MAT.trim, new THREE.BoxGeometry(0.03, 0.08, 0.04), place(new THREE.Matrix4(), p.x, p.y, p.z, 0, yaw, 0));
  });
}
function boat(scene, x, z, ry) {
  // lofted rowboat: pointed bow (t=1), flat transom stern (t=0), rounded bilge
  const L = 3.3, Wd = 0.66, D = 0.5, nl = 36, nr = 16; const pos = [], uv = [], idx = [];
  const half = (t) => Wd * (t < 0.55 ? 0.78 + 0.22 * Math.sin(t / 0.55 * Math.PI / 2) : Math.cos((t - 0.55) / 0.45 * Math.PI / 2) ** 0.8);
  const depth = (t) => D * (t < 0.6 ? 0.82 + 0.18 * Math.sin(t / 0.6 * Math.PI / 2) : 1 - 0.55 * ((t - 0.6) / 0.4) ** 1.6);
  const sheer = (t) => 0.1 * ((t - 0.45) * 2) ** 2 + (t > 0.85 ? (t - 0.85) * 0.6 : 0);
  for (let i = 0; i <= nl; i++) { const t = i / nl, w = Math.max(half(t), 0.004), d = depth(t), sh = sheer(t);
    for (let j = 0; j <= nr; j++) { const a = j / nr; const ang = (a - 0.5) * Math.PI; const sx = Math.sin(ang), cy = Math.cos(ang);
      const flat = Math.pow(Math.abs(sx), 0.75) * Math.sign(sx); pos.push((t - 0.5) * L, sh - cy * d * (0.55 + 0.45 * cy), flat * w); uv.push(t * 4, a); } }
  for (let i = 0; i < nl; i++) for (let j = 0; j < nr; j++) { const a = i * (nr + 1) + j, b = a + nr + 1; idx.push(a, b, a + 1, b, b + 1, a + 1); }
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); geo.setIndex(idx); geo.computeVertexNormals();
  const M0 = place(new THREE.Matrix4(), x, -0.42, z, 0, ry, 0.02);
  const hullT = T.wood(200, 45, 50, 8, [1, 1]);
  const hull = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ color: 0x2e8fbf, side: THREE.DoubleSide, roughness: 0.55, ...hullT }));
  hull.applyMatrix4(M0); hull.castShadow = hull.receiveShadow = true; scene.add(hull);
  // white boot stripe + red antifouling below waterline
  const stripe = geo.clone(); const sp = stripe.attributes.position; for (let k = 0; k < sp.count; k++) { sp.setY(k, Math.max(sp.getY(k), -0.2)); sp.setZ(k, sp.getZ(k) * 1.012); }
  stripe.computeVertexNormals();
  const st = new THREE.Mesh(stripe, new THREE.MeshStandardMaterial({ color: 0xfff6e0, roughness: 0.5, side: THREE.DoubleSide, clippingPlanes: [] })); st.scale.set(1, 1, 1);
  // transom board
  const tg = new THREE.Shape(); const tw = half(0) , td = depth(0); tg.moveTo(-tw, sheer(0)); for (let j = 0; j <= 12; j++) { const ang = (j / 12 - 0.5) * Math.PI; const cy = Math.cos(ang); tg.lineTo(Math.pow(Math.abs(Math.sin(ang)), 0.75) * Math.sign(Math.sin(ang)) * tw, sheer(0) - cy * td * (0.55 + 0.45 * cy)); }
  B.add('boatwood', MAT.wood(0x9a6a3e), new THREE.ExtrudeGeometry(tg, { depth: 0.05, bevelEnabled: false }), place(M0, -L / 2 - 0.02, 0, 0, 0, Math.PI / 2, 0));
  // gunwale rail following the sheer
  const rail = (sgn) => { const pts = []; for (let i = 0; i <= nl; i++) { const t = i / nl; pts.push(V((t - 0.5) * L, sheer(t) + 0.02, sgn * Math.max(half(t), 0.004))); } return new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 60, 0.035, 6); };
  for (const sg of [-1, 1]) B.add('boatwood', MAT.wood(0x9a6a3e), rail(sg), M0);
  // thwarts (seats), knees and floor boards
  for (const t of [0.2, 0.48, 0.72]) { const w = half(t) * 1.9; B.add('boatwood', MAT.wood(0xb07a48), new THREE.BoxGeometry(0.24, 0.045, w), place(M0, (t - 0.5) * L, sheer(t) - 0.12, 0)); }
  for (let k = -2; k <= 2; k++) B.add('boatwood', MAT.wood(0x8a5a32), new THREE.BoxGeometry(L * 0.62, 0.025, 0.09), place(M0, -0.15, -depth(0.4) * 0.95 + 0.06, k * 0.11));
  // oars resting across: shaft + blade, plus bronze oarlocks
  for (const sg of [-1, 1]) {
    const om = place(M0, 0.05, sheer(0.5) + 0.06, sg * half(0.5), 0, sg * 0.2, 0);
    B.add('oar', MAT.wood(0xd9b07a), new THREE.CylinderGeometry(0.025, 0.025, 2.6, 8).rotateX(Math.PI / 2), place(om, 0, 0, sg * 0.25));
    B.add('oar', MAT.wood(0xd9b07a), new THREE.BoxGeometry(0.16, 0.02, 0.55), place(om, 0, 0, sg * 1.7, 0, 0, 0));
    B.add('copper', MAT.copper, new THREE.TorusGeometry(0.05, 0.012, 6, 12, Math.PI), place(M0, 0.05, sheer(0.5) + 0.07, sg * half(0.5), 0, Math.PI / 2, 0));
  }
  // painted name on the bow
  const nc = canvas(256, 64); const nx = nc.getContext('2d'); nx.fillStyle = '#fff6e0'; nx.font = 'bold 40px Archivo Black, sans-serif'; nx.textAlign = 'center'; nx.fillText('LOOT II', 128, 46);
  for (const sg of [-1, 1]) { const nm = new THREE.Mesh(new THREE.PlaneGeometry(0.6, 0.15), new THREE.MeshStandardMaterial({ map: toTex(nc, { wrap: false }), transparent: true, roughness: 0.5 })); nm.applyMatrix4(place(M0, L * 0.22, sheer(0.72) - 0.13, sg * (half(0.72) + 0.01), 0, sg > 0 ? 0 : Math.PI, 0)); nm.rotateY(sg * -0.35); scene.add(nm); }
  // loot in the boat: cash bundles + sack
  for (let i = 0; i < 6; i++) { const b = C.banknote(); b.applyMatrix4(place(M0, rr(-0.7, -0.2), -0.28 + i * 0.03, rr(-0.2, 0.2), -Math.PI / 2, 0, rr(0, 3))); scene.add(b); }
  // mooring rope to a post
  const tgt = new THREE.Vector3().setFromMatrixPosition(place(M0, L / 2 - 0.05, sheer(1) + 0.02, 0));
  const post = V(x + (ry > 0 ? 0 : 0) + 1.3, 0, z + L / 2 + 0.9);
  mooringPost(scene, post.x, post.z, 1.1);
  const mid = tgt.clone().lerp(V(post.x, 0.6, post.z), 0.5); mid.y -= 0.35;
  B.add('rope', new THREE.MeshStandardMaterial({ color: 0xc9a46a, roughness: 0.95 }), new THREE.TubeGeometry(new THREE.QuadraticBezierCurve3(tgt, mid, V(post.x, 0.6, post.z)), 20, 0.02, 5), new THREE.Matrix4());
  ripples(scene, x, z, 2.0, 3);
}
function mooringPost(scene, x, z, h = 1.0) {
  B.add('post', MAT.wood(0x6a4a30), new THREE.CylinderGeometry(0.11, 0.13, h + 0.7, 12), place(new THREE.Matrix4(), x, -0.62 + (h + 0.7) / 2 - 0.35, z));
  B.add('trim', MAT.trim, new THREE.SphereGeometry(0.12, 12, 8, 0, Math.PI * 2, 0, Math.PI / 2), place(new THREE.Matrix4(), x, -0.62 + h + 0.0, z));
  B.add('mossPost', new THREE.MeshStandardMaterial({ color: 0x3f5a2c, roughness: 1 }), new THREE.CylinderGeometry(0.135, 0.14, 0.2, 12), place(new THREE.Matrix4(), x, -0.55, z));
  ripples(scene, x, z, 0.5, 2);
}
let _rip; function rippleTex() { if (_rip) return _rip; const c = canvas(256, 256); const g = c.getContext('2d'); g.translate(128, 128);
  for (let r = 30; r < 126; r += 22) { g.strokeStyle = `rgba(255,255,255,${0.55 * (1 - r / 130)})`; g.lineWidth = 5 * (1 - r / 140); g.beginPath(); g.arc(0, 0, r + Math.sin(r) * 2, 0, 7); g.stroke(); }
  return (_rip = toTex(c, { wrap: false })); }
function ripples(scene, x, z, size, n = 2) {
  for (let i = 0; i < n; i++) { const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: rippleTex(), transparent: true, depthWrite: false, opacity: 0.35 - i * 0.08, fog: true }));
    m.rotation.x = -Math.PI / 2; m.position.set(x + rr(-0.1, 0.1), -0.605 + i * 0.002, z + rr(-0.1, 0.1)); m.scale.set(size * (1 + i * 0.7), size * (1 + i * 0.7) * rr(0.8, 1), 1); m.renderOrder = 2; scene.add(m); }
}
function duck(scene, x, z, ry) {
  const g = new THREE.Group(); g.position.set(x, -0.6, z); g.rotation.y = ry; scene.add(g);
  const w = new THREE.MeshPhysicalMaterial({ color: 0xfffdf5, roughness: 0.6, sheen: 0.5 });
  const b = new THREE.Mesh(new THREE.SphereGeometry(0.2, 20, 14), w); b.scale.set(1.4, 0.8, 1); g.add(b);
  const h = new THREE.Mesh(new THREE.SphereGeometry(0.11, 16, 12), w); h.position.set(0.2, 0.2, 0); g.add(h);
  const bk = new THREE.Mesh(new THREE.ConeGeometry(0.04, 0.12, 8), new THREE.MeshStandardMaterial({ color: 0xff9a1f })); bk.rotation.z = -Math.PI / 2; bk.position.set(0.33, 0.19, 0); g.add(bk);
  for (const s of [-1, 1]) { const e = new THREE.Mesh(new THREE.SphereGeometry(0.018, 8, 6), MAT.dark); e.position.set(0.28, 0.23, s * 0.06); g.add(e); }
  const t = new THREE.Mesh(new THREE.ConeGeometry(0.08, 0.16, 8), w); t.rotation.z = 1.9; t.position.set(-0.3, 0.08, 0); g.add(t);
  g.traverse(o => { o.castShadow = true; });
  ripples(scene, x, z, 0.9, 2);
}
function cashPickup(scene, x, z) {
  const g = new THREE.Group(); g.position.set(x, 0, z); scene.add(g);
  for (let i = 0; i < 4; i++) { const b = new THREE.Mesh(new RoundedBoxGeometry(0.34, 0.05, 0.17, 1, 0.01), new THREE.MeshStandardMaterial({ map: T.bill(), roughness: 0.6 })); b.position.set(0, 0.03 + i * 0.05, 0); b.rotation.y = i * 0.2; b.castShadow = true; g.add(b);
    const band = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.055, 0.175), new THREE.MeshStandardMaterial({ color: 0xffc733 })); band.position.copy(b.position); band.rotation.y = i * 0.2; g.add(band); }
  const ring = new THREE.Mesh(new THREE.RingGeometry(0.42, 0.5, 48), new THREE.MeshBasicMaterial({ color: 0xffe08a, transparent: true, opacity: 0.85, side: THREE.DoubleSide })); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.02; g.add(ring);
}

// ---------------------------------------------------------------- clock tower (bank)
function clockTower(scene, x, z) {
  const M0 = place(new THREE.Matrix4(), x, 0, z);
  const stoneMat = MAT.stone; const pl = MAT.plaster(0xfff1d8);
  const box = (key, mat, w, h, d, y) => B.add(key, mat, new RoundedBoxGeometry(w, h, d, 1, 0.05), place(M0, 0, y, 0));
  box('stone', stoneMat, 7.5, 1.2, 7.5, 0.6);
  box('tower', pl, 6, 7, 6, 4.5);
  box('trim', MAT.trim, 6.5, 0.4, 6.5, 8.2);
  box('tower', pl, 4.8, 9, 4.8, 12.8);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) B.add('trim', MAT.trim, new THREE.BoxGeometry(0.45, 9, 0.45), place(M0, sx * 2.4, 12.8, sz * 2.4));
  box('trim', MAT.trim, 5.4, 0.45, 5.4, 17.5);
  // clock faces
  for (let i = 0; i < 4; i++) {
    const fm = place(M0, 0, 15.3, 0, 0, i * Math.PI / 2, 0);
    const face = new THREE.Mesh(new THREE.CircleGeometry(1.7, 64), new THREE.MeshStandardMaterial({ map: T.clockFace(), roughness: 0.4, emissive: MOOD.rush ? 0xffe2a0 : 0x000000, emissiveIntensity: 0.6, emissiveMap: MOOD.rush ? T.clockFace() : null }));
    face.applyMatrix4(place(fm, 0, 0, 2.43)); scene.add(face);
    B.add('gold', MAT.gold, new THREE.TorusGeometry(1.75, 0.13, 12, 64), place(fm, 0, 0, 2.45));
    B.add('iron', MAT.iron, new THREE.BoxGeometry(0.1, 1.1, 0.05), place(fm, 0.25, 0.45, 2.5, 0, 0, -0.55));
    B.add('iron', MAT.iron, new THREE.BoxGeometry(0.12, 0.8, 0.05), place(fm, -0.3, 0.12, 2.52, 0, 0, 1.3));
    // arched door / windows lower
    const ar = new THREE.Shape(); ar.moveTo(-0.9, 0); ar.lineTo(-0.9, 2.2); ar.absarc(0, 2.2, 0.9, Math.PI, 0, true); ar.lineTo(0.9, 0);
    B.add('glass', MAT.glass, new THREE.ShapeGeometry(ar, 16), place(M0, 0, 1.2, 0, 0, i * Math.PI / 2, 0).multiply(new THREE.Matrix4().makeTranslation(0, 0, 3.02)));
    for (let k = -1; k <= 1; k += 2) {
      const sw = new THREE.Shape(); sw.moveTo(-0.35, 0); sw.lineTo(-0.35, 1.2); sw.absarc(0, 1.2, 0.35, Math.PI, 0, true); sw.lineTo(0.35, 0);
      B.add('glass', MAT.glass, new THREE.ShapeGeometry(sw, 12), place(M0, 0, 10.0, 0, 0, i * Math.PI / 2, 0).multiply(new THREE.Matrix4().makeTranslation(k * 1.2, 0, 2.42)));
    }
  }
  // belfry with arches + columns
  box('tower', pl, 4.4, 0.4, 4.4, 17.9);
  for (let i = 0; i < 4; i++) for (let k = -1; k <= 1; k++) {
    const cm = place(M0, 0, 0, 0, 0, i * Math.PI / 2, 0);
    B.add('trim', MAT.trim, new THREE.CylinderGeometry(0.16, 0.18, 2.6, 12), place(cm, k * 1.95, 19.4, 1.95));
  }
  for (let i = 0; i < 4; i++) { const cm = place(M0, 0, 0, 0, 0, i * Math.PI / 2, 0); const a = new THREE.Shape(); a.moveTo(-2.2, 0); a.lineTo(2.2, 0); a.lineTo(2.2, 0.9); a.lineTo(-2.2, 0.9); a.lineTo(-2.2, 0);
    for (const k of [-1, 1]) { const h = new THREE.Path(); h.absarc(k * 0.97, 0, 0.8, 0, Math.PI, false); a.holes.push(h); }
    B.add('tower', pl, new THREE.ExtrudeGeometry(a, { depth: 0.3, bevelEnabled: false, curveSegments: 16 }), place(cm, 0, 20.4, 1.95)); }
  B.add('gold', MAT.gold, new THREE.SphereGeometry(0.9, 24, 16, 0, Math.PI * 2, 0, Math.PI / 2), place(M0, 0, 18.3, 0));
  box('trim', MAT.trim, 5.0, 0.5, 5.0, 21.6);
  // spire with tiles
  const sp = new THREE.ConeGeometry(3.3, 6.5, 4, 8); sp.rotateY(Math.PI / 4);
  const spm = new THREE.Mesh(sp, new THREE.MeshStandardMaterial({ color: 0xd2563a, roughness: 0.7, ...T.tile() }));
  spm.material.map.repeat.set(8, 8); spm.material.normalMap.repeat.set(8, 8);
  spm.applyMatrix4(place(M0, 0, 25.1, 0)); spm.castShadow = true; scene.add(spm);
  B.add('gold', MAT.gold, new THREE.CylinderGeometry(0.06, 0.06, 2.2, 8), place(M0, 0, 29.2, 0));
  B.add('gold', MAT.gold, new THREE.SphereGeometry(0.3, 16, 12), place(M0, 0, 28.6, 0));
  B.add('gold', MAT.gold, new THREE.CylinderGeometry(0.45, 0.45, 0.08, 24), place(M0, 0.45, 29.8, 0, 0, 0, Math.PI / 2));
  // BANK lettering band
  const bc = canvas(1024, 128); const bg = bc.getContext('2d'); bg.fillStyle = '#14213d'; bg.fillRect(0, 0, 1024, 128); bg.fillStyle = '#ffc733'; bg.font = 'bold 84px Georgia, serif'; bg.textAlign = 'center'; bg.fillText('BANK  OF  STEAL  ESTATE', 512, 96);
  for (let i = 0; i < 4; i++) { const m = new THREE.Mesh(new THREE.PlaneGeometry(5.6, 0.7), new THREE.MeshStandardMaterial({ map: toTex(bc, { wrap: false }), roughness: 0.5 })); m.applyMatrix4(place(M0, 0, 0, 0, 0, i * Math.PI / 2, 0).multiply(new THREE.Matrix4().makeTranslation(0, 7.4, 3.03))); scene.add(m); }
}

// ---------------------------------------------------------------- terrain bits
function canal(scene, renderer, cx, cw, z0, z1) {
  const len = z1 - z0, cz = (z0 + z1) / 2;
  const wn = T.waterNormals(); wn.repeat.set(1, 1);
  const water = new Water(new THREE.PlaneGeometry(cw, len), { textureWidth: 1024, textureHeight: 1024, waterNormals: wn, sunDirection: V(-0.55, 0.45, 0.25).normalize(), sunColor: 0xfff0d0, waterColor: MOOD.rush ? 0x1a2a40 : 0x1f5f6a, distortionScale: 0.7, fog: true, alpha: 1 });
  water.material.uniforms.size.value = 6;
  water.rotation.x = -Math.PI / 2; water.position.set(cx, -0.62, cz); scene.add(water);
  for (const s of [-1, 1]) {
    const wall = new THREE.Mesh(new THREE.BoxGeometry(0.7, 1.5, len), MAT.stoneLong);
    MAT.stoneLong.map.repeat.set(len / 3, 1);
    wall.position.set(cx + s * (cw / 2 + 0.35), -0.55, cz); wall.receiveShadow = true; wall.castShadow = true; scene.add(wall);
    const cap = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.18, len), MAT.trim); cap.position.set(cx + s * (cw / 2 + 0.35), 0.2, cz); cap.castShadow = cap.receiveShadow = true; scene.add(cap);
    // waterline moss
    const moss = new THREE.Mesh(new THREE.PlaneGeometry(len, 0.35), new THREE.MeshStandardMaterial({ color: 0x3f5a2c, roughness: 1, transparent: true, opacity: 0.8 }));
    moss.rotation.y = -s * Math.PI / 2; moss.position.set(cx + s * (cw / 2 - 0.005), -0.48, cz); scene.add(moss);
    const fc = canvas(1024, 64); const fx = fc.getContext('2d');
    for (let i = 0; i < 1600; i++) { const px = rr(0, 1024), py = Math.abs(rr(0, 1) * rr(0, 1)) * 64; fx.fillStyle = `rgba(255,255,255,${(0.5 * (1 - py / 64)).toFixed(2)})`; fx.beginPath(); fx.ellipse(px, py, rr(2, 9), rr(1, 3), 0, 0, 7); fx.fill(); }
    const ft = toTex(fc); ft.repeat.set(len / 6, 1);
    const foam = new THREE.Mesh(new THREE.PlaneGeometry(len, 0.55), new THREE.MeshBasicMaterial({ map: ft, transparent: true, depthWrite: false, opacity: 0.55, fog: true }));
    foam.rotation.set(-Math.PI / 2, 0, s > 0 ? Math.PI / 2 : -Math.PI / 2); foam.position.set(cx + s * (cw / 2 - 0.27), -0.6, cz); foam.renderOrder = 2; scene.add(foam);
  }
  const bed = new THREE.Mesh(new THREE.PlaneGeometry(cw, len), new THREE.MeshStandardMaterial({ color: 0x23484a })); bed.rotation.x = -Math.PI / 2; bed.position.set(cx, -1.3, cz); scene.add(bed);
  // lily pads
  const lp = new THREE.CircleGeometry(0.28, 20, 0.3, Math.PI * 2 - 0.3);
  for (let i = 0; i < 26; i++) { const s = rnd() < 0.5 ? -1 : 1; B.add('lily', new THREE.MeshStandardMaterial({ color: 0x4f8f3a, roughness: 0.6, side: THREE.DoubleSide }), lp, place(new THREE.Matrix4(), cx + s * (cw / 2 - rr(0.3, 1.0)), -0.6, rr(z0 + 10, z1 - 20), -Math.PI / 2, 0, rr(0, 6), rr(0.7, 1.3), rr(0.7, 1.3), 1)); }
}
function bridge(scene, cx, cw, z) {
  const M0 = place(new THREE.Matrix4(), cx, 0, z);
  const span = cw + 1.6;
  const arch = new THREE.Shape(); arch.moveTo(-span / 2, -1.4); arch.lineTo(-span / 2, 0.35); arch.lineTo(span / 2, 0.35); arch.lineTo(span / 2, -1.4); arch.lineTo(span / 2 - 0.8, -1.4);
  arch.absarc(0, -1.9, span / 2 - 0.8 + 0.3, 0.2, Math.PI - 0.2, false); arch.lineTo(-span / 2, -1.4);
  const ag = new THREE.ExtrudeGeometry(arch, { depth: 3.2, bevelEnabled: true, bevelSize: 0.05, bevelThickness: 0.05, bevelSegments: 2, curveSegments: 24 });
  const uv = ag.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / 2.5, uv.getY(i) / 2.5);
  const am = new THREE.Mesh(ag, MAT.stone); am.applyMatrix4(place(M0, 0, 0, -1.6, 0, 0, 0)); am.castShadow = am.receiveShadow = true; scene.add(am);
  const deck = new THREE.Mesh(new THREE.BoxGeometry(span, 0.06, 3.0), new THREE.MeshStandardMaterial({ color: 0xffffff, ...T.dirt(), roughness: 0.95 })); deck.applyMatrix4(place(M0, 0, 0.38, 0)); deck.receiveShadow = true; scene.add(deck);
  for (const s of [-1, 1]) {
    B.add('trim', MAT.trim, new RoundedBoxGeometry(span, 0.16, 0.36, 1, 0.04), place(M0, 0, 1.25, s * 1.45));
    for (let k = 0; k <= 13; k++) { const bx = -span / 2 + 0.3 + k * (span - 0.6) / 13; const prof = [[0.08, 0], [0.12, 0.1], [0.07, 0.35], [0.11, 0.55], [0.07, 0.7], [0.1, 0.8]].map(([a, b]) => new THREE.Vector2(a, b)); B.add('trim', MAT.trim, new THREE.LatheGeometry(prof, 10), place(M0, bx, 0.4, s * 1.45)); }
    for (const e of [-1, 1]) { B.add('trim', MAT.trim, new RoundedBoxGeometry(0.5, 1.2, 0.5, 1, 0.05), place(M0, e * span / 2, 0.95, s * 1.45)); lampPost(scene, cx + e * span / 2, z + s * 1.45, 0); }
  }
}

// ---------------------------------------------------------------- the world
function bounce(scene, renderer, rush, SHOT) {
  // capture the built town into a cube map: light probe for coloured bounce + a reflection env that holds the buildings
  const rt = new THREE.WebGLCubeRenderTarget(256, { type: THREE.HalfFloatType, generateMipmaps: false });
  const cam = new THREE.CubeCamera(0.3, 400, rt); cam.position.set(1.5, 1.6, SHOT === 'street' ? -6 : -1); scene.add(cam);
  const hidden = []; scene.traverse(o => { if (o.userData.char) { o.visible = false; hidden.push(o); } });
  cam.update(renderer, scene);
  hidden.forEach(o => o.visible = true);
  const ready = Promise.resolve(LightProbeGenerator.fromCubeRenderTarget(renderer, rt)).then(lp => { lp.intensity = rush ? 0.55 : 0.6; scene.add(lp); }).catch(e => console.log('T: probe failed', e.message));
  const pm = new THREE.PMREMGenerator(renderer); scene.environment = pm.fromCubemap(rt.texture).texture; scene.environmentIntensity = rush ? 0.4 : 0.65;
  const h = scene.getObjectByName('hemi'); if (h) h.intensity *= 0.6;
  return ready;
}
function puddles(scene, list) {
  for (const [x, z, rx, rz] of list) {
    const sh = new THREE.Shape(); const n = 40; for (let i = 0; i <= n; i++) { const a = i / n * Math.PI * 2; const r = 1 + 0.18 * Math.sin(a * 3 + x) + 0.1 * Math.sin(a * 5 + z); const px = Math.cos(a) * rx * r, py = Math.sin(a) * rz * r; i ? sh.lineTo(px, py) : sh.moveTo(px, py); }
    const g = new THREE.ShapeGeometry(sh, 8);
    const rf = new Reflector(g, { textureWidth: 1024, textureHeight: 1024, color: 0x8f9aa0, clipBias: 0.003 });
    rf.rotation.x = -Math.PI / 2; rf.position.set(x, 0.1, z); scene.add(rf);
    // wet dark rim
    const rim = new THREE.Mesh(new THREE.ShapeGeometry(sh, 8), new THREE.MeshStandardMaterial({ color: 0x3a3228, roughness: 0.25, transparent: true, opacity: 0.55, depthWrite: false }));
    rim.rotation.x = -Math.PI / 2; rim.position.set(x, 0.097, z); rim.scale.set(1.15, 1.18, 1); scene.add(rim);
  }
}
function groundLitter(scene) {
  // fallen petals (yellow) and leaves on the road and sidewalk
  const pg = new THREE.PlaneGeometry(0.04, 0.085, 1, 2); { const p = pg.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, Math.abs(p.getY(i)) * 0.15); pg.rotateX(-Math.PI / 2); }
  const lg = new THREE.PlaneGeometry(0.14, 0.2, 2, 2); { const p = lg.attributes.position; for (let i = 0; i < p.count; i++) { p.setX(i, p.getX(i) * (1 - Math.abs(p.getY(i)) * 4)); p.setZ(i, Math.abs(p.getX(i)) * 0.3); } lg.rotateX(-Math.PI / 2); }
  const n = 1100; const pm = new THREE.InstancedMesh(pg, new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.7, side: THREE.DoubleSide }), n);
  const lm = new THREE.InstancedMesh(lg, new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.8, side: THREE.DoubleSide }), 260);
  for (let i = 0; i < n; i++) { const near = rnd() < 0.6; const x = near ? rr(2.2, 3.2) : rr(-1.7, 5.1), z = rr(-45, 12), y = x > 2.9 ? 0.145 : 0.085;
    pm.setMatrixAt(i, new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rr(-0.2, 0.2), rr(0, 6.3), rr(-0.2, 0.2))), V(1, 1, 1)));
    pm.setColorAt(i, new THREE.Color().setHSL(rr(0.1, 0.13), 0.95, rr(0.45, 0.58))); }
  for (let i = 0; i < 260; i++) { const x = rnd() < 0.6 ? rr(2.4, 5.1) : rr(-1.7, 2.9), z = rr(-50, 12), y = x > 2.9 ? 0.15 : 0.09;
    lm.setMatrixAt(i, new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rr(-0.25, 0.25), rr(0, 6.3), rr(-0.25, 0.25))), V(1, 1, 1).multiplyScalar(rr(0.6, 1.0))));
    lm.setColorAt(i, new THREE.Color().setHSL(rr(0.06, 0.14), rr(0.45, 0.65), rr(0.28, 0.4))); }
  for (const m of [pm, lm]) { m.receiveShadow = true; scene.add(m); }
  // moss tufts between cobbles along the road edges
  const tg = new THREE.SphereGeometry(0.045, 8, 5); tg.scale(1, 0.25, 1);
  const tm = new THREE.InstancedMesh(tg, new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 1 }), 700);
  for (let i = 0; i < 700; i++) { const edge = rnd() < 0.7; const x = edge ? (rnd() < 0.5 ? rr(-1.7, -1.3) : rr(2.5, 2.85)) : rr(-1.6, 2.8); tm.setMatrixAt(i, new THREE.Matrix4().compose(V(x, 0.07, rr(-60, 13)), new THREE.Quaternion(), V(1, 1, 1).multiplyScalar(rr(0.5, 1.4)))); tm.setColorAt(i, new THREE.Color().setHSL(rr(0.19, 0.24), 0.35, rr(0.14, 0.2))); }
  tm.receiveShadow = true; scene.add(tm);
}
function sunBeams(scene, rush) {
  // soft light shafts slanting from the sun across the street (additive, depth-tested)
  const c = canvas(64, 256); const g = c.getContext('2d'); const gr = g.createLinearGradient(0, 0, 0, 256); gr.addColorStop(0, 'rgba(255,255,255,0)'); gr.addColorStop(0.3, 'rgba(255,255,255,0.8)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 256);
  const hg = g.createLinearGradient(0, 0, 64, 0); const t = toTex(c, { wrap: false });
  const sunD = V(-34, rush ? 9 : 22, 14).normalize();
  const mat = new THREE.MeshBasicMaterial({ map: t, color: rush ? 0xffa060 : 0xfff0c8, transparent: true, opacity: rush ? 0.13 : 0.07, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, fog: false });
  for (let i = 0; i < 9; i++) {
    const z = -6 - i * 6.5 + rr(-1.5, 1.5); const w = rr(1.2, 2.6), len = 26;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, len), mat);
    const center = V(-3, 4, z).addScaledVector(sunD, 6);
    m.position.copy(center); m.quaternion.setFromUnitVectors(V(0, 1, 0), sunD); m.rotateY(rr(-0.3, 0.3) + Math.PI / 2); scene.add(m);
  }
}
let PIGEON = null; const RIDGE = [];
function clutter(scene) {
  const SW = 0.14; const M = new THREE.Matrix4();
  const iron = MAT.iron;
  // café terrace in front of THE VAULT: round tables, bistro chairs, parasols
  const parasol = (x, z, cA, cB) => {
    B.add('iron', iron, new THREE.CylinderGeometry(0.025, 0.025, 2.3, 8), place(M, x, SW + 1.15, z));
    const n = 8; const cg = new THREE.ConeGeometry(1.05, 0.38, n * 2, 1, true); const cp = cg.attributes.position;
    for (let i = 0; i < cp.count; i++) { const a = Math.atan2(cp.getZ(i), cp.getX(i)); if (cp.getY(i) < 0) { const k = 1 - 0.06 * Math.abs(Math.cos(a * n / 2)); cp.setX(i, cp.getX(i) * k); cp.setZ(i, cp.getZ(i) * k); } }
    cg.computeVertexNormals();
    const cc = canvas(256, 32); const cx = cc.getContext('2d'); for (let i = 0; i < 16; i++) { cx.fillStyle = i % 2 ? cA : cB; cx.fillRect(i * 16, 0, 16, 32); }
    const um = new THREE.Mesh(cg, new THREE.MeshStandardMaterial({ map: toTex(cc, { wrap: true }), side: THREE.DoubleSide, roughness: 0.8, normalMap: T.fabric().normalMap })); um.position.set(x, SW + 2.25, z); um.castShadow = um.receiveShadow = true; scene.add(um);
    const val = new THREE.Mesh(new THREE.CylinderGeometry(1.0, 1.0, 0.12, n * 2, 1, true), um.material); val.position.set(x, SW + 2.0, z); scene.add(val);
    B.add('gold', MAT.gold, new THREE.SphereGeometry(0.05, 10, 8), place(M, x, SW + 2.47, z));
  };
  const table = (x, z) => {
    B.add('trim', MAT.trim, new THREE.CylinderGeometry(0.34, 0.34, 0.035, 28), place(M, x, SW + 0.74, z));
    B.add('iron', iron, new THREE.CylinderGeometry(0.03, 0.03, 0.72, 8), place(M, x, SW + 0.37, z));
    B.add('iron', iron, new THREE.CylinderGeometry(0.2, 0.22, 0.03, 16), place(M, x, SW + 0.015, z));
    // cup + saucer + pastry plate
    B.add('trim', MAT.trim, new THREE.CylinderGeometry(0.07, 0.06, 0.01, 16), place(M, x + 0.1, SW + 0.765, z + 0.05));
    B.add('cup', new THREE.MeshStandardMaterial({ color: 0xfff6e0, roughness: 0.3 }), new THREE.CylinderGeometry(0.04, 0.032, 0.07, 14), place(M, x + 0.1, SW + 0.805, z + 0.05));
    B.add('croissant', new THREE.MeshStandardMaterial({ color: 0xd8902e, roughness: 0.6 }), new THREE.TorusGeometry(0.05, 0.025, 8, 12, Math.PI), place(M, x - 0.12, SW + 0.78, z - 0.06, Math.PI / 2, 0, 0.4));
  };
  const chair = (x, z, ry) => {
    const cm = place(M, x, SW, z, 0, ry, 0);
    B.add('seat', MAT.wood(0x2e8f7a), new THREE.CylinderGeometry(0.2, 0.2, 0.04, 18), place(cm, 0, 0.45, 0));
    for (const [lx, lz] of [[-0.13, -0.13], [0.13, -0.13], [-0.13, 0.13], [0.13, 0.13]]) B.add('iron', iron, new THREE.CylinderGeometry(0.014, 0.014, 0.46, 6), place(cm, lx, 0.22, lz, lz * 0.5, 0, -lx * 0.5));
    B.add('iron', iron, new THREE.TorusGeometry(0.19, 0.016, 6, 20, Math.PI), place(cm, 0, 0.72, -0.17, 0, 0, 0));
    for (const lx of [-0.19, 0.19]) B.add('iron', iron, new THREE.CylinderGeometry(0.014, 0.014, 0.3, 6), place(cm, lx, 0.6, -0.18));
    for (const lx of [-0.08, 0, 0.08]) B.add('seat', MAT.wood(0x2e8f7a), new THREE.BoxGeometry(0.03, 0.22, 0.015), place(cm, lx, 0.66, -0.18));
  };
  for (const [z, a, b] of [[-7.4, '#b83a3a', '#fff6e0'], [-9.9, '#2ec4a6', '#fff6e0']]) { parasol(4.35, z, a, b); table(4.35, z); chair(4.35 - 0.55, z + 0.1, Math.PI / 2 + 0.2); chair(4.35 + 0.5, z - 0.15, -Math.PI / 2 + 0.3); chair(4.35, z - 0.6, 0.1); }
  // chalkboard A-frame menu
  const mb = canvas(128, 192); const mx = mb.getContext('2d'); mx.fillStyle = '#1f2a26'; mx.fillRect(0, 0, 128, 192); mx.fillStyle = '#fff6e0'; mx.font = 'bold 22px sans-serif'; mx.textAlign = 'center'; mx.fillText('TODAY', 64, 34); mx.font = '15px sans-serif'; ['gold croissant', 'coin cookies', 'safe-cracker', 'espresso'].forEach((t, i) => mx.fillText(t, 64, 70 + i * 26)); mx.strokeStyle = '#ffc733'; mx.strokeRect(8, 8, 112, 176);
  for (const sg of [-1, 1]) { const bm = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.75, 0.03), [MAT.wood(0x7a4a2a), MAT.wood(0x7a4a2a), MAT.wood(0x7a4a2a), MAT.wood(0x7a4a2a), new THREE.MeshStandardMaterial({ map: toTex(mb, { wrap: false }), roughness: 0.9 }), MAT.wood(0x7a4a2a)]); bm.position.set(3.75 + sg * 0.12, SW + 0.36, -11.3); bm.rotation.set(0, Math.PI / 2 + (sg > 0 ? Math.PI : 0), sg * 0.16); bm.castShadow = true; scene.add(bm); }
  // bicycle leaning on the wall
  {
    const bmz = place(M, 4.98, SW, -14.2, 0, Math.PI / 2 + 0.0, 0.1);
    const fr = new THREE.MeshStandardMaterial({ color: 0xff4d3d, roughness: 0.35, metalness: 0.3 });
    for (const wx of [-0.52, 0.52]) {
      B.add('tyre', MAT.dark, new THREE.TorusGeometry(0.33, 0.035, 10, 36), place(bmz, wx, 0.36, 0));
      B.add('chrome', MAT.chrome || MAT.gold, new THREE.TorusGeometry(0.3, 0.012, 6, 36), place(bmz, wx, 0.36, 0));
      for (let k = 0; k < 12; k++) B.add('chrome', MAT.chrome || MAT.gold, new THREE.CylinderGeometry(0.003, 0.003, 0.6, 3), place(bmz, wx, 0.36, 0, 0, 0, k * Math.PI / 12));
    }
    const tube = (a, b) => { const d = b.clone().sub(a); const g = new THREE.CylinderGeometry(0.02, 0.02, d.length(), 8); const m = new THREE.Matrix4().compose(a.clone().add(b).multiplyScalar(0.5), new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d.normalize()), V(1, 1, 1)); B.add('bikeFrame', fr, g, new THREE.Matrix4().multiplyMatrices(bmz, m)); };
    const rw = V(-0.52, 0.36, 0), bb = V(-0.05, 0.33, 0), st = V(-0.2, 0.85, 0), hd = V(0.38, 0.9, 0), fw = V(0.52, 0.36, 0);
    tube(rw, bb); tube(bb, st); tube(st, hd); tube(bb, hd); tube(rw, st); tube(hd, fw); tube(hd, V(0.33, 1.08, 0));
    B.add('iron', iron, new THREE.CylinderGeometry(0.015, 0.015, 0.5, 6).rotateX(Math.PI / 2), place(bmz, 0.33, 1.08, 0));
    B.add('seat2', MAT.dark, new THREE.SphereGeometry(0.09, 12, 8).scale(1.4, 0.35, 0.8), place(bmz, -0.22, 0.92, 0));
    const bk = new THREE.Mesh(new THREE.CylinderGeometry(0.17, 0.14, 0.2, 16, 1, true), new THREE.MeshStandardMaterial({ color: 0xc9a46a, roughness: 0.95, side: THREE.DoubleSide, map: T.burlap().map })); bk.applyMatrix4(place(bmz, 0.6, 0.92, 0)); bk.castShadow = true; scene.add(bk);
    scene.add(crown(new THREE.Vector3().setFromMatrixPosition(place(bmz, 0.6, 1.06, 0)), 0.16, 0.1, 0.16, 50, 0.12, 0.12));
  }
  // market stall on the far promenade
  {
    const sm = place(M, -11.4, 0.1, -40, 0, Math.PI / 2, 0);
    for (const [lx, lz] of [[-1.1, -0.55], [1.1, -0.55], [-1.1, 0.55], [1.1, 0.55]]) B.add('stallwood', MAT.wood(0x8a5a32), new THREE.BoxGeometry(0.08, 2.2, 0.08), place(sm, lx, 1.1, lz));
    B.add('stallwood', MAT.wood(0x8a5a32), new THREE.BoxGeometry(2.4, 0.08, 1.2), place(sm, 0, 0.85, 0));
    const cc = canvas(256, 32); const cx = cc.getContext('2d'); for (let i = 0; i < 12; i++) { cx.fillStyle = i % 2 ? '#ffc733' : '#fff6e0'; cx.fillRect(i * 22, 0, 22, 32); }
    const roof = new THREE.Mesh(new THREE.PlaneGeometry(2.6, 1.5, 8, 4), new THREE.MeshStandardMaterial({ map: toTex(cc, { wrap: true }), side: THREE.DoubleSide, roughness: 0.85, normalMap: T.fabric().normalMap }));
    const rp = roof.geometry.attributes.position; for (let i = 0; i < rp.count; i++) rp.setZ(i, Math.sin((rp.getX(i) / 2.6 + 0.5) * Math.PI * 6) * 0.03);
    roof.geometry.computeVertexNormals(); roof.applyMatrix4(place(sm, 0, 2.3, 0.1, -Math.PI / 2 + 0.3, 0, 0)); roof.castShadow = true; scene.add(roof);
    for (let i = 0; i < 3; i++) { const ix = (i - 1) * 0.75; const bm = place(sm, ix, 0.95, 0.1); B.add('crate', MAT.wood(0xb07a48), new THREE.BoxGeometry(0.6, 0.18, 0.5), bm);
      const col = [0xff4d3d, 0xffc733, 0x9ccc3a][i]; for (let k = 0; k < 14; k++) B.add('fruit' + col, new THREE.MeshStandardMaterial({ color: col, roughness: 0.45 }), new THREE.SphereGeometry(0.065, 10, 8), place(bm, rr(-0.24, 0.24), 0.12 + rr(0, 0.06), rr(-0.2, 0.2))); }
    const sg = canvas(256, 64); const sx = sg.getContext('2d'); sx.fillStyle = '#14213d'; sx.fillRect(0, 0, 256, 64); sx.fillStyle = '#ffc733'; sx.font = 'bold 34px sans-serif'; sx.textAlign = 'center'; sx.fillText('FRESH FRUIT', 128, 44);
    const sgm = new THREE.Mesh(new THREE.PlaneGeometry(1.4, 0.35), new THREE.MeshStandardMaterial({ map: toTex(sg, { wrap: false }), roughness: 0.8 })); sgm.applyMatrix4(place(sm, 0, 1.85, 0.62)); scene.add(sgm);
  }
  // pigeons on ridges and on the street
  const pigeon = (x, y, z, ry) => { const g = new THREE.Group(); const gm = new THREE.MeshStandardMaterial({ color: 0x8c8f9a, roughness: 0.8 });
    const b = new THREE.Mesh(new THREE.SphereGeometry(0.09, 12, 8), gm); b.scale.set(1.5, 0.95, 1); g.add(b);
    const h = new THREE.Mesh(new THREE.SphereGeometry(0.05, 10, 8), gm); h.position.set(0.12, 0.08, 0); g.add(h);
    const nk = new THREE.Mesh(new THREE.SphereGeometry(0.055, 10, 8), new THREE.MeshStandardMaterial({ color: 0x5f8a7a, roughness: 0.4, metalness: 0.3 })); nk.position.set(0.08, 0.04, 0); g.add(nk);
    const bk = new THREE.Mesh(new THREE.ConeGeometry(0.012, 0.04, 6), new THREE.MeshStandardMaterial({ color: 0x333333 })); bk.rotation.z = -Math.PI / 2; bk.position.set(0.18, 0.08, 0); g.add(bk);
    const t = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.015, 0.07), gm); t.position.set(-0.16, 0.0, 0); t.rotation.z = 0.3; g.add(t);
    g.position.set(x, y, z); g.rotation.y = ry; g.traverse(o => o.castShadow = true); scene.add(g); };
  [[4.0, -16.5, 0.6], [4.3, -16.8, 2.2], [3.7, -17.2, -1.0], [0.9, -24, 1.2], [1.3, -24.4, 3.0]].forEach(([x, z, r]) => pigeon(x, x > 2.9 ? SW + 0.08 : 0.15, z, r));
  PIGEON = pigeon; for (const [v, r] of RIDGE) pigeon(v.x, v.y, v.z, r);
}
export function buildWorld(scene, renderer, camera, SHOT, P, ANIM = false) {
  setSeed(42);
  materials(); pools();
  const rush = MOOD.rush;
  const sky = skyMaterial();
  const env = new THREE.Scene(); env.add(new THREE.Mesh(new THREE.SphereGeometry(50, 32, 16), sky));
  scene.environment = new THREE.PMREMGenerator(renderer).fromScene(env, 0.04).texture;
  const bgScene = new THREE.Scene(); bgScene.add(new THREE.Mesh(new THREE.SphereGeometry(900, 48, 24), sky)); scene.environmentIntensity = rush ? 0.35 : 0.7;
  scene.fog = new THREE.Fog(rush ? 0xc98a7a : 0xf2dcc0, 40, 260);
  // clouds
  const cc = canvas(512, 256); const cx = cc.getContext('2d');
  for (let i = 0; i < 90; i++) { const x = rr(80, 432), y = 150 - Math.sin((x - 80) / 352 * Math.PI) * rr(30, 70), r = rr(24, 60); const g = cx.createRadialGradient(x, y - r * 0.3, 0, x, y, r); g.addColorStop(0, 'rgba(255,255,255,0.95)'); g.addColorStop(0.65, 'rgba(250,244,238,0.7)'); g.addColorStop(1, 'rgba(240,230,230,0)'); cx.fillStyle = g; cx.beginPath(); cx.arc(x, y, r, 0, 7); cx.fill(); }
  const ct = toTex(cc, { wrap: false });
  for (let i = 0; i < 14; i++) { const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: ct, fog: false, transparent: true, depthWrite: false, color: rush ? 0xffb8a0 : 0xffffff })); const s = rr(90, 170); sp.scale.set(s, s * 0.45, 1); sp.position.set(rr(-260, 260), rr(55, 120), rr(-420, -260)); bgScene.add(sp); }
  { const rt = new THREE.WebGLCubeRenderTarget(2048, { type: THREE.HalfFloatType }); const cc_ = new THREE.CubeCamera(1, 2000, rt); cc_.position.set(0, 2, 0); cc_.update(renderer, bgScene); scene.background = rt.texture; }

  // lights
  const sun = new THREE.DirectionalLight(rush ? 0xff9058 : 0xffe1b5, rush ? 2.4 : 3.4);
  sun.position.set(-34, rush ? 9 : 22, 14).add(V(0, 0, -12)); sun.target.position.set(0, 0, -12);
  sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096);
  Object.assign(sun.shadow.camera, { left: -32, right: 32, top: 34, bottom: -34, near: 1, far: 120 });
  sun.shadow.bias = -0.0003; sun.shadow.normalBias = 0.02; sun.shadow.radius = 3;
  scene.add(sun, sun.target);
  const hemi = new THREE.HemisphereLight(rush ? 0x8a7ac0 : 0xcfe2ff, rush ? 0x6a4a40 : 0x9a8060, rush ? 0.7 : 0.9); hemi.name = 'hemi'; scene.add(hemi);

  // ground
  const gr = T.grass(); gr.map.repeat.set(60, 60); gr.normalMap.repeat.set(60, 60);
  const CX = -6.2, CW = 7;
  {
    const sh = new THREE.Shape(); sh.moveTo(-250, -250); sh.lineTo(250, -250); sh.lineTo(250, 250); sh.lineTo(-250, 250); sh.lineTo(-250, -250);
    const hl = new THREE.Path(); const x0 = CX - CW / 2 - 0.7, x1 = CX + CW / 2 + 0.7; hl.moveTo(x0, -20); hl.lineTo(x0, 74); hl.lineTo(x1, 74); hl.lineTo(x1, -20); hl.lineTo(x0, -20); sh.holes.push(hl);
    const gg = new THREE.ShapeGeometry(sh); const uv = gg.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / 500 + 0.5, uv.getY(i) / 500 + 0.5);
    const ground = new THREE.Mesh(gg, new THREE.MeshStandardMaterial({ map: gr.map, normalMap: gr.normalMap, roughness: 1 })); ground.rotation.x = -Math.PI / 2; ground.receiveShadow = true; scene.add(ground);
  }
  // road: dirt base + instanced cobbles
  const RX0 = -1.7, RX1 = 2.9, Z0 = 14, Z1 = -66;
  const dt = T.mossDirt(); dt.map.repeat.set(3, 50); dt.normalMap.repeat.set(3, 50);
  const road = new THREE.Mesh(new THREE.PlaneGeometry(RX1 - RX0, Z0 - Z1 + 30), new THREE.MeshStandardMaterial({ map: dt.map, normalMap: dt.normalMap, color: 0x8a7a66, roughness: 1 }));
  road.rotation.x = -Math.PI / 2; road.position.set((RX0 + RX1) / 2, 0.005, (Z0 + Z1 - 30) / 2); road.receiveShadow = true; scene.add(road);
  {
    const cb = T.cobble(); const geo = new RoundedBoxGeometry(0.2, 0.1, 0.2, 2, 0.04);
    const gp = geo.attributes.position; for (let i = 0; i < gp.count; i++) if (gp.getY(i) > 0.02) gp.setY(i, gp.getY(i) + 0.02 * (1 - (gp.getX(i) ** 2 + gp.getZ(i) ** 2) / 0.02)); geo.computeVertexNormals();
    const mat = new THREE.MeshStandardMaterial({ color: 0xffffff, map: cb.map, normalMap: cb.normalMap, roughness: 0.75 });
    const cnt = Math.ceil((RX1 - RX0) / 0.23) * Math.ceil((Z0 - Z1) / 0.23);
    const im = new THREE.InstancedMesh(geo, mat, cnt); let k = 0;
    const base = new THREE.Color(0xb3a48e);
    for (let r = 0, z = Z0; z > Z1; z -= 0.23, r++) for (let x = RX0 + 0.12 + (r % 2) * 0.115; x < RX1 - 0.1; x += 0.23) {
      const c = Math.abs(x - 0.6) < 0.25 ? new THREE.Color(0xd7cfc0) : base.clone().offsetHSL(rr(-0.02, 0.02), rr(-0.08, 0.05), rr(-0.12, 0.1));
      im.setMatrixAt(k, new THREE.Matrix4().compose(V(x + rr(-0.012, 0.012), rr(-0.01, 0.01), z + rr(-0.012, 0.012)), new THREE.Quaternion().setFromEuler(new THREE.Euler(rr(-0.04, 0.04), rr(-0.12, 0.12), rr(-0.04, 0.04))), V(rr(0.9, 1.08), rr(0.8, 1.1), rr(0.9, 1.08))));
      im.setColorAt(k, c); k++;
    }
    im.count = k; im.receiveShadow = true; im.castShadow = false; scene.add(im);
  }
  // sidewalk (right) with curb
  const sw = T.stone([1, 1]);
  const swm = new THREE.MeshStandardMaterial({ color: 0xe9e0d0, map: sw.map.clone(), normalMap: sw.normalMap.clone(), roughness: 0.9 });
  swm.map.repeat.set(1.2, 40); swm.normalMap.repeat.set(1.2, 40); swm.map.needsUpdate = swm.normalMap.needsUpdate = true;
  const side = new THREE.Mesh(new THREE.BoxGeometry(2.3, 0.14, Z0 - Z1 + 30), swm); side.position.set(4.05, 0.07, (Z0 + Z1 - 30) / 2); side.receiveShadow = true; scene.add(side);
  const curb = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.18, Z0 - Z1 + 30), MAT.trim); curb.position.set(2.92, 0.09, (Z0 + Z1 - 30) / 2); curb.receiveShadow = curb.castShadow = true; scene.add(curb);
  // canal + verge on the left, far-bank promenade
  canal(scene, renderer, CX, CW, -96, 72 - 96 + 96 > 0 ? 20 : 20);
  const verge = new THREE.Mesh(new THREE.BoxGeometry(1.0, 0.12, Z0 - Z1 + 30), new THREE.MeshStandardMaterial({ map: gr.map, normalMap: gr.normalMap, roughness: 1 })); verge.position.set(-2.2, 0.06, (Z0 + Z1 - 30) / 2); verge.receiveShadow = true; scene.add(verge);
  const prom = new THREE.Mesh(new THREE.BoxGeometry(3.0, 0.1, 140), swm); prom.position.set(-11.2, 0.05, -30); prom.receiveShadow = true; scene.add(prom);
  railing(CX + CW / 2 + 0.2, -60, 13);
  railing(CX - CW / 2 - 0.2, -60, 13);

  // buildings: right side Gold Bar Blvd (faces -x)
  const R = -Math.PI / 2, Lr = Math.PI / 2;
  const right = [
    { z: 6.0, w: 6.8, floors: 3, color: 0xffcf5a, shutterCol: 0x2e8f7a, ground: 'shop', awning: ['#ff4d3d', '#fff6e0'], sign: ['PENNY\'S', 'pastries', '#14213d', '#ffc733'], flag: '#ffc733', plaque: ['GOLD BAR BLVD', '#ffc733'] },
    { z: -1.2, w: 6.4, floors: 4, color: 0xfbe2a6, shutterCol: 0x3d6fb0, balcony: true, flag: '#ffc733', ivy: true, arched: true },
    { z: -8.2, w: 6.6, floors: 3, color: 0xf6b847, shutterCol: 0xb83a3a, ground: 'shop', awning: ['#2ec4a6', '#fff6e0'], sign: ['THE VAULT', 'café & bakery', '#7a1414', '#ffe08a'], flag: '#ffc733' },
    { z: -15.0, w: 6.2, floors: 3, color: 0xffe9b8, shutterCol: 0x2e8f7a, balcony: true, flag: '#ffc733', posters: [[-2.4, 0], [-1.75, 2]] },
    { z: -22.0, w: 6.8, floors: 4, color: 0xffc23d, shutterCol: 0x14213d, ground: 'shop', awning: ['#14213d', '#ffc733'], sign: ['GOLD & CO', 'jewellers', '#14213d', '#ffc733'], flag: '#ffc733' },
    { z: -29.2, w: 6.4, floors: 3, color: 0xff7b63, shutterCol: 0xfff6e0, flag: '#ff4d3d', balcony: true, plaque: ['RED INK RD', '#ff4d3d'], turret: true },
    { z: -36.2, w: 6.6, floors: 4, color: 0xff6a55, shutterCol: 0x2e8f7a, ground: 'shop', awning: ['#ffc733', '#fff6e0'], sign: ['IOU', 'pawn shop', '#ff4d3d', '#fff6e0'], flag: '#ff4d3d' },
    { z: -43.4, w: 6.6, floors: 3, color: 0xff8a6a, shutterCol: 0x3d6fb0, flag: '#ff4d3d', balcony: true, arched: true },
    { z: -50.6, w: 6.6, floors: 3, color: 0xffb08a, shutterCol: 0x2e8f7a, flag: '#ff4d3d' },
    { z: -57.8, w: 6.6, floors: 4, color: 0xff7b63, shutterCol: 0xfff6e0, flag: '#ff4d3d' },
  ];
  right.forEach((b, i) => building(scene, { ...b, x: 8.2 + (i % 2) * 0.1, d: 6, rotY: R, roofTint: (i % 3) * 0.01 }));
  // far bank: Royalty Row (violet) then Mint St (teal), facing +x
  const left = [
    { z: 4, w: 6.6, floors: 3, color: 0xa48cff, shutterCol: 0xfff6e0, flag: '#7b61ff', balcony: true, plaque: ['ROYALTY ROW', '#7b61ff'] },
    { z: -3.2, w: 6.4, floors: 4, color: 0x9277f2, shutterCol: 0xffc733, flag: '#7b61ff', ground: 'shop', awning: ['#7b61ff', '#fff6e0'], sign: ['CROWN', 'hats & capes', '#7b61ff', '#fff6e0'] },
    { z: -10.4, w: 6.6, floors: 3, color: 0xb7a3ff, shutterCol: 0x2e8f7a, flag: '#7b61ff', ivy: true, arched: true },
    { z: -17.6, w: 6.4, floors: 4, color: 0x9a82ff, shutterCol: 0xfff6e0, flag: '#7b61ff', balcony: true, turret: true },
    { z: -24.8, w: 6.6, floors: 3, color: 0x55d4b6, shutterCol: 0xff6a55, flag: '#2ec4a6', ground: 'shop', awning: ['#2ec4a6', '#fff6e0'], sign: ['MINT', 'ice cream', '#2ec4a6', '#fff6e0'], plaque: ['MINT ST', '#2ec4a6'] },
    { z: -32.0, w: 6.4, floors: 3, color: 0x49c9aa, shutterCol: 0xfff6e0, flag: '#2ec4a6', balcony: true },
    { z: -39.2, w: 6.6, floors: 4, color: 0x6fdcc2, shutterCol: 0x3d6fb0, flag: '#2ec4a6' },
    { z: -46.4, w: 6.6, floors: 3, color: 0x49c9aa, shutterCol: 0xff6a55, flag: '#2ec4a6' },
    { z: -53.6, w: 6.6, floors: 4, color: 0x5fd3b8, shutterCol: 0xfff6e0, flag: '#2ec4a6' },
  ];
  left.forEach((b, i) => building(scene, { ...b, x: -15.7 - (i % 2) * 0.1, d: 6, rotY: Lr, roofTint: (i % 3) * 0.01 }));
  // background town: blocks of simpler roofs behind both sides (still tiled)
  for (let i = 0; i < 9; i++) building(scene, { x: 15.2, z: 4 - i * 7.6, w: 7.2, d: 6, floors: 2 + (i % 3), color: [0xffd88a, 0xffc0a0, 0xf6e6c8][i % 3], shutterCol: 0x2e8f7a, rotY: R, lit: 0 });
  for (let i = 0; i < 8; i++) building(scene, { x: -22.7, z: 2 - i * 7.6, w: 7.2, d: 6, floors: 2 + ((i + 1) % 3), color: [0xc8b8ff, 0x9fe3cf, 0xf6e6c8][i % 3], shutterCol: 0xfff6e0, rotY: Lr, lit: 0 });

  // bridge, clock tower plaza
  bridge(scene, CX, CW, -27);
  {
    const isl = new THREE.Mesh(new THREE.CylinderGeometry(13, 13.5, 1.2, 64), MAT.stone); isl.position.set(-3.5, -0.4, -82); isl.receiveShadow = true; scene.add(isl);
    const plaza = new THREE.Mesh(new THREE.CircleGeometry(12.6, 64), new THREE.MeshStandardMaterial({ color: 0xffffff, ...T.dirt(), roughness: 0.95 })); plaza.rotation.x = -Math.PI / 2; plaza.position.set(-3.5, 0.21, -82); plaza.receiveShadow = true; scene.add(plaza);
    clockTower(scene, -3.5, -82);
    for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2; tree(scene, -3.5 + Math.cos(a) * 10, -82 + Math.sin(a) * 10, 0.9); }
  }

  // street furniture
  for (let z = 10; z > -62; z -= 9) lampPost(scene, 3.35, z, Math.PI / 2);
  for (let z = 6; z > -62; z -= 12) lampPost(scene, -10.3, z, -Math.PI / 2);
  bench(4.6, 2.6, -Math.PI / 2); bench(4.6, -18.5, -Math.PI / 2); bench(-11.6, -6, Math.PI / 2); bench(-11.6, -30, Math.PI / 2);
  barrel(4.7, 8.6); barrel(4.55, 9.35, 0.9); crate(4.75, 0, 7.7, 0.2, 0.62, 0xff8a1f); crate(4.45, 0, 8.1, -0.1, 0.55, 0xd8262f); crate(4.7, 0.37, 7.85, 0.05, 0.5, 0x9ccc3a);
  barrel(4.7, -11.2); crate(4.6, 0, -12.0, 0.3, 0.6, 0xffc733);
  // long planters on the sidewalk edge with sunflowers
  const flowers = [];
  for (const [z0, z1] of [[1.5, -6.5], [-11, -19], [-24.5, -33], [-39, -47]]) {
    B.add('leafBox', MAT.leafBox, new RoundedBoxGeometry(0.7, 0.5, z0 - z1, 1, 0.05), place(new THREE.Matrix4(), 3.45, 0.39, (z0 + z1) / 2));
    for (let z = z0 - 0.3; z > z1 + 0.3; z -= rr(0.3, 0.45)) flowers.push([3.45 + rr(-0.18, 0.18), z, rr(1.3, 2.0), -Math.PI / 2 - 0.4]);
    scene.add(crown(V(3.45, 0.75, (z0 + z1) / 2), 0.36, 0.2, (z0 - z1) / 2, Math.round((z0 - z1) * 30), 0.2, 0.28));
  }
  // canal verge sunflowers (face the road / sun)
  for (let z = 13; z > -62; z -= (z > 0 ? rr(0.9, 1.6) : rr(0.4, 0.6))) if (Math.abs(z + 27) > 3) flowers.push([-2.2 + rr(-0.3, 0.3), z, z > 0 ? rr(0.9, 1.5) : rr(1.2, 2.0), Math.PI / 2 - 0.6]);
  // far bank planters
  for (let z = 10; z > -60; z -= rr(0.4, 0.6)) if (Math.abs(z + 27) > 3) flowers.push([-10.1 + rr(-0.15, 0.15), z, rr(1.0, 1.6), Math.PI / 2 + 0.6]);
  sunflowers(scene, flowers);
  grassField(scene, [[-2.7, -1.75, -62, 14], [-12.6, -9.9, -60, 12]], 62000);
  grassField(scene, [[5.02, 5.2, -60, 12]], 2600, 0.14);
  // wildflowers in the verge
  for (let i = 0; i < 900; i++) P_.flower.push(place(new THREE.Matrix4(), rr(-2.65, -1.8), rr(0.15, 0.4), rr(-60, 14), 0, 0, 0, 0.7, 0.7, 0.7), new THREE.Color(pick([0xffffff, 0xffe066, 0xb48cff, 0xff8fb1])));
  // trees along the far promenade and behind
  for (let z = 9; z > -60; z -= 11) tree(scene, -11.4, z, 1.0);
  [[19, -12], [20, -40], [-27, -20], [-28, -50], [12, -68], [-18, -70], [10, -95], [-20, -96], [3, -110]].forEach(([x, z], i) => tree(scene, x, z, 1.4 + (i % 3) * 0.2, 0.25 + (i % 2) * 0.03));
  // bunting across the street + laundry over the canal
  const bc = [0xff4d3d, 0xffc733, 0x2ec4a6, 0x7b61ff, 0xfff6e0, 0x4da3ff];
  for (const z of [-4.5, -18.5, -32.5, -46]) bunting(V(5.25, 7.6, z), V(-12.55, 7.2, z + 2.0), 1.3, 34, bc);
  laundry(V(5.25, 9.0, -25.5), V(-12.55, 9.6, -12.5), 1.6);
  // canal life
  boat(scene, -4.6, -9, 0.05 + Math.PI / 2); duck(scene, -7.4, -2.5, 0.7); duck(scene, -7.9, -3.6, 0.4); duck(scene, -6.9, -4.2, 1.0);
  // hills
  for (let i = 0; i < 12; i++) { const h = new THREE.Mesh(new THREE.SphereGeometry(rr(40, 80), 32, 16), new THREE.MeshStandardMaterial({ map: gr.map, roughness: 1, color: 0xd8f0b0 })); h.scale.y = rr(0.14, 0.28); h.position.set(rr(-240, 240), -2, rr(-300, -150)); h.receiveShadow = true; scene.add(h); }

  // mooring posts along the canal
  for (const [px, pz] of [[CX + CW / 2 - 0.4, -2], [CX + CW / 2 - 0.4, -16], [CX - CW / 2 + 0.4, -6], [CX - CW / 2 + 0.4, -20]]) mooringPost(scene, px, pz, 1.0);
  clutter(scene);
  groundLitter(scene);
  if (SHOT === 'hero' || SHOT === 'rush' || SHOT === 'anim') puddles(scene, [[0.4, -1.6, 1.3, 0.55], [2.05, 3.3, 0.7, 0.35]]);
  if (rush || SHOT === 'street') sunBeams(scene, rush);

  // ---------------- shot setup
  let focus = null;
  const add = (o, x, z, ry, s = 1) => { C.rimify(o, rush ? 0xffb89a : 0xfff1dc, rush ? 0.45 : 0.3); o.userData.char = true; o.position.set(x, x > 2.9 ? 0.14 : 0, z); o.rotation.y = ry; o.scale.setScalar(s); scene.add(o); return o; };
  if (SHOT === 'play') {
    const h = shop('pizza', 2, 'scream', { carried: true }); C.setPhase(0.6); const pig = add(C.oinkers('run', { carry: h }), 0.6, 1.5, Math.PI + 0.06, 1.0); h.rotation.y += Math.PI; C.setPhase(0);
    add(C.sackett(), 1.9, -9, -0.15, 1.1); add(C.ching(), -0.6, -24, 0.1, 1.0);
    const n = shop('cactus', 1, 'sleep'); n.position.set(1.6, 0, -19); n.rotation.y = -0.3; scene.add(n);
    camera.position.set(-1.0, 5.4, 10.8); camera.lookAt(0.0, 2.3, -6); camera.fov = 55; focus = null;
  } else if (SHOT === 'steal') {
    C.setPhase(0.6); const pig = add(C.oinkers('run', { carry: shop('donut', 2, 'scream', { carried: true }) }), 1.35, 1.2, 0.3, 1.0);
    C.setPhase(2.2); add(C.vaultie('chase'), -0.75, -3.6, 0.22, 1.0); C.setPhase(0);
    for (let i = 0; i < 12; i++) { const r = new THREE.Mesh(new THREE.DodecahedronGeometry(rr(0.05, 0.13), 0), new THREE.MeshStandardMaterial({ color: 0x6b4630, roughness: 1 })); r.position.set(rr(0.2, 2.2), rr(0.1, 1.5), rr(-2.2, 0.4)); r.castShadow = true; scene.add(r); }
    camera.position.set(-1.1, 1.25, 11.2); camera.lookAt(0.5, 4.0, -10); camera.fov = 48;
    focus = { d: 7.6, a: 0.0004, m: 0.004 };
  } else if (SHOT === 'hero' || SHOT === 'rush') {
    if (!ANIM) {
      add(C.oinkers('run', { deed: true }), 1.55, 2.3, 0.35, 1.0);
      add(C.vaultie('chase'), -0.3, -4.2, 0.25, 1.0);
      for (let i = 0; i < 9; i++) { const n = C.banknote(); n.position.set(rr(0.9, 2.4), rr(0.4, 1.9), rr(0.2, 1.4)); n.rotation.set(rr(0, 6), rr(0, 6), rr(0, 6)); n.userData.note = true; scene.add(n); }
    }
    cashPickup(scene, 0.2, -13); cashPickup(scene, 1.6, -21);
    camera.position.set(-0.3, 1.75, 8.6); camera.lookAt(0.1, 2.4, -20); camera.fov = 44;
    focus = { d: 6.4, a: 0.00045, m: 0.004 };
  } else if (SHOT === 'crew') {
    const cs = [C.oinkers('idle', { cape: true }), C.vaultie(), C.sackett(), C.ching('wave')];
    const xs = [-1.2, 0.3, 1.8, 3.45];
    cs.forEach((c, i) => add(c, xs[i], 3.6 + (i === 1 || i === 2 ? 0.3 : 0), 0.2 - i * 0.12, i === 2 ? 1.1 : 1));
    camera.position.set(1.15, 1.3, 11.6); camera.lookAt(1.15, 1.3, 0); camera.fov = 31;
    focus = { d: 7.9, a: 0.0008, m: 0.006 };
  } else if (SHOT === 'street') {
    camera.position.set(-4.0, 9.0, 16); camera.lookAt(-2.5, 3.5, -40); camera.fov = 46;
    add(C.oinkers('run', { deed: true }), 1.4, 0.5, 0.2, 1.0); add(C.vaultie('chase'), 0.4, -3, 0.3, 1.0);
    add(C.sackett(), -11.0, -14, 1.6, 1.1); add(C.ching(), 4.2, -24, -1.2, 1.0);
    cashPickup(scene, 0.2, -13);
  } else if (SHOT === 'win') {
    camera.position.set(2.2, 4.6, 0); camera.lookAt(5.2, 4.6, -6); camera.fov = 40;
  } else if (SHOT.startsWith('p')) {
    const i = +SHOT.slice(1);
    const c = [C.oinkers('idle', { cape: true }), C.vaultie(), C.sackett(), C.ching('wave')][i];
    add(c, 0.6, 3.0, -0.35, i === 2 ? 1.1 : 1);
    camera.position.set(1.5, 1.35, 8.4); camera.lookAt(0.6, 1.12, 3.0); camera.fov = 31;
    focus = { d: 5.45, a: 0.0016, m: 0.008 };
  }
  camera.updateProjectionMatrix();
  B.flush(scene);
  for (const k in P_) if (P_[k]) P_[k].done(scene);
  const ready = bounce(scene, renderer, rush, SHOT);
  return { focus, ready };
}
