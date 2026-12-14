// Shared helpers: seeded random, tileable noise, canvas textures with generated normal maps.
import * as THREE from 'three';

let seed = 1234567;
export const setSeed = (s) => { seed = s; };
export const rnd = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
export const rr = (a, b) => a + (b - a) * rnd();
export const ri = (a, b) => Math.floor(rr(a, b + 1));
export const pick = (arr) => arr[Math.floor(rnd() * arr.length)];

// ---------- tileable value noise (period p)
function hash(x, y, s) {
  let h = (x * 374761393 + y * 668265263 + s * 2147483647) | 0;
  h = (h ^ (h >>> 13)) * 1274126177 | 0;
  return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
}
export function noise2(x, y, p = 256, s = 0) {
  const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi;
  const u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
  const m = (a) => ((a % p) + p) % p;
  const a = hash(m(xi), m(yi), s), b = hash(m(xi + 1), m(yi), s), c = hash(m(xi), m(yi + 1), s), d = hash(m(xi + 1), m(yi + 1), s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
export function fbm(x, y, oct = 5, p = 8, s = 0) {
  let f = 0, amp = 0.5, tot = 0;
  for (let i = 0; i < oct; i++) { f += noise2(x, y, p, s + i * 17) * amp; tot += amp; x *= 2; y *= 2; p *= 2; amp *= 0.5; }
  return f / tot;
}

// ---------- canvas helpers
export function canvas(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
export function toTex(c, { repeat = [1, 1], srgb = true, wrap = true } = {}) {
  const t = new THREE.CanvasTexture(c);
  if (wrap) { t.wrapS = t.wrapT = THREE.RepeatWrapping; }
  t.repeat.set(...repeat);
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 16;
  return t;
}
// draw(g, w, h) for colour, height(g, w, h) for a grey height map -> {map, normalMap}
export function texSet(w, h, draw, height, { repeat = [1, 1], strength = 2.5 } = {}) {
  const cc = canvas(w, h); draw(cc.getContext('2d'), w, h);
  const out = { map: toTex(cc, { repeat }) };
  if (height) {
    const hc = canvas(w, h); const hg = hc.getContext('2d');
    hg.fillStyle = '#808080'; hg.fillRect(0, 0, w, h); height(hg, w, h);
    out.normalMap = heightToNormal(hc, strength, repeat);
  }
  return out;
}
export function heightToNormal(hc, strength = 2.5, repeat = [1, 1]) {
  const w = hc.width, h = hc.height;
  const d = hc.getContext('2d').getImageData(0, 0, w, h).data;
  const nc = canvas(w, h); const ng = nc.getContext('2d'); const out = ng.createImageData(w, h);
  const H = (x, y) => d[((((y % h) + h) % h) * w + (((x % w) + w) % w)) * 4] / 255;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const dx = (H(x + 1, y) - H(x - 1, y)) * strength, dy = (H(x, y + 1) - H(x, y - 1)) * strength;
    const l = Math.hypot(dx, dy, 1);
    const i = (y * w + x) * 4;
    out.data[i] = (-dx / l * 0.5 + 0.5) * 255; out.data[i + 1] = (dy / l * 0.5 + 0.5) * 255; out.data[i + 2] = (1 / l * 0.5 + 0.5) * 255; out.data[i + 3] = 255;
  }
  ng.putImageData(out, 0, 0);
  return toTex(nc, { repeat, srgb: false });
}
// per-pixel painter using a function (x,y)->[r,g,b] (0..255)
export function pixels(g, w, h, fn) {
  const im = g.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const c = fn(x, y); const i = (y * w + x) * 4;
    im.data[i] = c[0]; im.data[i + 1] = c[1]; im.data[i + 2] = c[2]; im.data[i + 3] = c.length > 3 ? c[3] : 255;
  }
  g.putImageData(im, 0, 0);
}
export const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
export const lerp = (a, b, t) => a + (b - a) * t;

// wrap geometry around a vertical cylinder of radius R (x -> angle), used for masks and decals on round bodies
export function wrapCyl(geo, R) {
  const p = geo.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), z = p.getZ(i); const a = x / R, r = R + z;
    p.setXYZ(i, Math.sin(a) * r, p.getY(i), Math.cos(a) * r);
  }
  geo.computeVertexNormals();
  return geo;
}
// wrap onto a sphere of radius R centred at origin (x->longitude, y->latitude)
export function wrapSphere(geo, R) {
  const p = geo.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i); const lon = x / R, lat = y / R, r = R + z;
    p.setXYZ(i, Math.sin(lon) * Math.cos(lat) * r, Math.sin(lat) * r, Math.cos(lon) * Math.cos(lat) * r);
  }
  geo.computeVertexNormals();
  return geo;
}
