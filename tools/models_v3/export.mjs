// node export.mjs <output folder>  -> one .glb per model
import { writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { house, roots, KINDS } from './houses.mjs';
import { townHouse, arch, clockTower, props } from './town.mjs';

// The exporter wants a browser's FileReader.
globalThis.FileReader = class {
  readAsArrayBuffer(blob) { blob.arrayBuffer().then((r) => { this.result = r; this.onloadend?.(); }); }
  readAsDataURL(blob) { blob.arrayBuffer().then((r) => { this.result = 'data:;base64,' + Buffer.from(r).toString('base64'); this.onloadend?.(); }); }
};
const out = process.argv[2];
mkdirSync(out, { recursive: true });
const models = [roots(), clockTower(), ...props()];
for (const kind of KINDS) for (const floors of [1, 2, 3]) models.push(house(kind, floors));
for (let i = 0; i < 8; i++) models.push(townHouse(i));
for (let i = 0; i < 3; i++) models.push(arch(i));
for (const k of models) {
  const data = await new GLTFExporter().parseAsync(k.build(), { binary: true });
  writeFileSync(join(out, k.name + '.glb'), Buffer.from(data));
  console.log(k.name, Math.round(k.triangles()), 'triangles', Math.round(data.byteLength / 1024), 'KB');
}
