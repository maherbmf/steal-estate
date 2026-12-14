import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { BokehPass } from 'three/addons/postprocessing/BokehPass.js';
import * as C from './chars.js';
import { shop } from './shops.js';
import { buildWorld, skyMaterial, MOOD } from './world.js';

const P = new URLSearchParams(location.search);
const SHOT = P.get('shot') || 'studio';
const W = +(P.get('w') || 1600), H = +(P.get('h') || 900);
const PAINT = +(P.get('paint') || 0);
const AO = P.get('ao') !== '0';
MOOD.rush = P.get('mood') === 'rush';
const log = (...a) => console.log('T:', ...a);
const t0 = performance.now();

const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setSize(W, H); renderer.setPixelRatio(1);
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.0;
document.body.appendChild(renderer.domElement);
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(40, W / H, 0.1, 1200);

let focus = null;
const ANIM = SHOT === 'anim';
// motion-blur mask: limbs, gloves, shoes, cape and flying notes go on layer 1
function tagBlur(root, all = false) {
  root.updateMatrixWorld(true); const c = new THREE.Vector3().setFromMatrixPosition(root.matrixWorld);
  root.traverse(o => { if (!o.isMesh) return; if (all) { o.layers.enable(1); return; }
    o.geometry.computeBoundingSphere(); const p = o.geometry.boundingSphere.center.clone().applyMatrix4(o.matrixWorld).sub(c);
    const lateral = Math.hypot(p.x, p.z), cape = o.material && o.material.vertexColors && o.material.side === THREE.DoubleSide;
    if (p.y < 0.62 || lateral > 0.62 || cape || o.geometry.type === 'TubeGeometry') o.layers.enable(1); });
}
window.tagBlur = tagBlur;
if (SHOT === 'studio') {
  const sky = skyMaterial();
  scene.add(new THREE.Mesh(new THREE.SphereGeometry(500, 32, 16), sky));
  const env = new THREE.Scene(); env.add(new THREE.Mesh(new THREE.SphereGeometry(50, 32, 16), sky));
  scene.environment = new THREE.PMREMGenerator(renderer).fromScene(env, 0.04).texture; scene.environmentIntensity = 0.7;
  const sun = new THREE.DirectionalLight(0xffe2b8, 3.2); sun.position.set(-6, 8, 9); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048);
  Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6 }); sun.shadow.radius = 3; sun.shadow.bias = -0.0003; scene.add(sun);
  const rim = new THREE.DirectionalLight(0xbfd8ff, 2.0); rim.position.set(5, 5, -8); scene.add(rim);
  scene.add(new THREE.HemisphereLight(0xcfe3ff, 0x9a7a55, 0.8));
  const fl = new THREE.Mesh(new THREE.CircleGeometry(30, 64), new THREE.MeshStandardMaterial({ color: 0xe8d9bd, roughness: 0.9 })); fl.rotation.x = -Math.PI / 2; fl.receiveShadow = true; scene.add(fl);
  if (P.get('set') === 'shops') {
    ['donut', 'pizza', 'fish', 'cactus'].forEach((k, i) => { const f = [1, 2, 3, 2][i]; const o = shop(k, f, ['sleep', 'smug', 'sleep', 'scream'][i]); o.position.set((i - 1.5) * 3.3, 0, 0); o.rotation.y = 0.32 - i * 0.2; scene.add(o); });
    Object.assign(sun.shadow.camera, { left: -10, right: 10, top: 9, bottom: -6 }); sun.shadow.camera.updateProjectionMatrix();
  }
  if (P.get('set') === 'street') {
    fl.material.color.set(0x9ccf6a);
    const path = new THREE.Mesh(new THREE.BoxGeometry(22, 0.06, 2.6), new THREE.MeshStandardMaterial({ color: 0xe9d9b8, roughness: 0.95 })); path.position.set(0, 0.02, 2.9); path.receiveShadow = true; scene.add(path);
    const L = [['donut', 1, 'smug'], ['donut', 2, 'smug'], ['donut', 1, 'smug'], ['fish', 3, 'sleep'], null, 'hole'];
    L.forEach((q, i) => { const x = (i - 2.5) * 3.1; const set = i < 3;
      const pad = new THREE.Mesh(new THREE.BoxGeometry(2.75, 0.1, 2.5), new THREE.MeshStandardMaterial({ color: q === 'hole' ? 0x6b4630 : set ? 0xffd45c : 0xd9c7a2, roughness: 0.9 })); pad.position.set(x, 0.04, 0); pad.receiveShadow = true; scene.add(pad);
      if (Array.isArray(q)) { const o = shop(...q); o.position.set(x, 0.09, 0); o.rotation.y = 0.1 - i * 0.04; scene.add(o); }
      if (q === 'hole') for (let k = 0; k < 24; k++) { const r = new THREE.Mesh(new THREE.DodecahedronGeometry(0.1 + (k % 4) * 0.06, 0), new THREE.MeshStandardMaterial({ color: 0x5a3824, roughness: 1 })); const a = k / 24 * 6.28; r.position.set(x + Math.cos(a) * 1.1, 0.12, Math.sin(a) * 0.95); r.rotation.set(k, k * 2, 0); r.castShadow = true; scene.add(r); }
    });
    const c = C.ching('wave'); c.position.set(5.0, 0, 3.0); c.rotation.y = -0.3; C.rimify(c); scene.add(c);
    Object.assign(sun.shadow.camera, { left: -13, right: 13, top: 10, bottom: -8 }); sun.shadow.camera.updateProjectionMatrix();
  }
  const crew = P.get('set') ? [] : [C.oinkers('idle', { cape: P.get('cape') !== '0' }), C.vaultie(), C.sackett(), C.ching()];
  const only = P.get('only');
  crew.forEach((c, i) => { if (only !== null && +only !== i) return; c.position.set(only !== null ? 0 : (i - 1.5) * 1.6, 0, 0); c.rotation.y = only !== null ? +(P.get('yaw') || 0.35) : 0.15 - i * 0.1; scene.add(c); });
  if (only !== null) { camera.position.set(0, 1.15, 4.0); camera.lookAt(0, 0.95, 0); camera.fov = 32; }
  else { camera.position.set(0, 1.3, 9.2); camera.lookAt(0, 0.9, 0); camera.fov = 34; }
  if (P.get('set')) { camera.position.set(0, 3.0, 17); camera.lookAt(0, 2.35, 0); camera.fov = 26; }
  if (P.get('set') === 'street') { camera.position.set(-1.5, 5.6, 22); camera.lookAt(0, 1.9, 0); camera.fov = 29; }
  camera.updateProjectionMatrix();
} else {
  const shot = buildWorld(scene, renderer, camera, SHOT === 'anim' ? 'hero' : SHOT, P, ANIM);
  focus = shot.focus;
  if (shot.ready) await shot.ready;
}
log('built', ((performance.now() - t0) / 1000).toFixed(1));

const composer = new EffectComposer(renderer);
composer.setSize(W, H);
composer.addPass(new RenderPass(scene, camera));
// motion blur (mask-based, screen-space directional)
const maskRT = new THREE.WebGLRenderTarget(W, H);
const depthRT = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType });
const BLUR = +(P.get('mblur') || (SHOT === 'hero' || SHOT === 'rush' || ANIM ? 1 : 0));
const mbPass = new ShaderPass({
  uniforms: { tDiffuse: { value: null }, tMask: { value: maskRT.texture }, dir: { value: new THREE.Vector2(0.006, -0.002) }, amt: { value: BLUR } },
  vertexShader: `varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
  fragmentShader: `uniform sampler2D tDiffuse; uniform sampler2D tMask; uniform vec2 dir; uniform float amt; varying vec2 vUv;
    void main(){ vec4 base=texture2D(tDiffuse,vUv); float m0=0.; vec3 acc=vec3(0.); float w=0.;
      for(int i=-6;i<=6;i++){ vec2 uv=vUv+dir*amt*float(i)/6.; float m=texture2D(tMask,uv).r; m0=max(m0,m); float k=m; acc+=texture2D(tDiffuse,uv).rgb*k; w+=k; }
      vec3 bl = w>0.? acc/w : base.rgb; float mk=texture2D(tMask,vUv).r;
      gl_FragColor=vec4(mix(base.rgb, bl, clamp(max(mk, m0*0.6),0.,1.)*step(0.001,amt)),1.); }`
});
function renderMask() {
  const bg = scene.background, fog = scene.fog, om = scene.overrideMaterial;
  scene.background = null; scene.fog = null; scene.overrideMaterial = new THREE.MeshBasicMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  camera.layers.set(1); renderer.setRenderTarget(maskRT); renderer.setClearColor(0x000000, 1); renderer.clear(); renderer.render(scene, camera);
  camera.layers.set(0); scene.background = bg; scene.fog = fog; scene.overrideMaterial = om; renderer.setRenderTarget(null);
}
const DEPTHMAT = new THREE.MeshBasicMaterial({ side: THREE.DoubleSide, toneMapped: false, fog: false });
DEPTHMAT.onBeforeCompile = sh => { sh.vertexShader = 'varying float vD;\n' + sh.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n vD = -mvPosition.z;'); sh.fragmentShader = 'varying float vD;\n' + sh.fragmentShader.replace('#include <dithering_fragment>', '#include <dithering_fragment>\n gl_FragColor = vec4(vD / 400., 0., 0., 1.);'); };
function renderDepth() {
  const bg = scene.background, om = scene.overrideMaterial;
  scene.background = null; scene.overrideMaterial = DEPTHMAT;
  renderer.setRenderTarget(depthRT); renderer.setClearColor(0xffffff, 1); renderer.clear(); renderer.render(scene, camera);
  scene.background = bg; scene.overrideMaterial = om; renderer.setRenderTarget(null);
}
if (BLUR) composer.addPass(mbPass);
let ao = null;
if (AO) {
  ao = new GTAOPass(scene, camera, W, H);
  ao.updateGtaoMaterial({ radius: 0.5, distanceExponent: 1.4, thickness: 1.2, scale: 1.0, samples: 16 });
  ao.blendIntensity = 0.9;
  composer.addPass(ao);
}
let bokeh = null;
if (focus) { bokeh = new BokehPass(scene, camera, { focus: focus.d, aperture: focus.a, maxblur: focus.m || 0.006 }); composer.addPass(bokeh); }
composer.addPass(new UnrealBloomPass(new THREE.Vector2(W, H), MOOD.rush ? 0.38 : 0.25, 0.5, MOOD.rush ? 0.82 : 0.9));
// painterly pass on the far background only (depth-masked Kuwahara); PAINT>0 also lets it reach the foreground
const PB = +(P.get('pbg') ?? 1);
if (PB || PAINT) {
  composer.addPass(new ShaderPass({
    uniforms: { tDiffuse: { value: null }, tDepth: { value: depthRT.texture }, res: { value: new THREE.Vector2(W, H) }, near: { value: PAINT ? 0 : 22 }, far: { value: PAINT ? 1 : 60 }, rad: { value: Math.max(2, Math.round(W / 800)) } },
    vertexShader: `varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
    fragmentShader: `uniform sampler2D tDiffuse; uniform sampler2D tDepth; uniform vec2 res; uniform float near; uniform float far; uniform float rad; varying vec2 vUv;
      void main(){
        vec3 src = texture2D(tDiffuse,vUv).rgb; float d = texture2D(tDepth,vUv).r*400.;
        float k = smoothstep(near, far, d); if(k<0.01){ gl_FragColor=vec4(src,1.); return; }
        vec3 m[4]; vec3 s[4]; for(int q=0;q<4;q++){ m[q]=vec3(0.); s[q]=vec3(0.); }
        float n = 16.; vec2 st = rad/4./res;
        for(int j=0;j<4;j++) for(int i=0;i<4;i++){
          vec2 o=vec2(float(i),float(j))*st;
          vec3 a=texture2D(tDiffuse,vUv+vec2(-o.x,-o.y)).rgb; m[0]+=a; s[0]+=a*a;
          vec3 b=texture2D(tDiffuse,vUv+vec2(o.x,-o.y)).rgb; m[1]+=b; s[1]+=b*b;
          vec3 c=texture2D(tDiffuse,vUv+vec2(o.x,o.y)).rgb; m[2]+=c; s[2]+=c*c;
          vec3 e=texture2D(tDiffuse,vUv+vec2(-o.x,o.y)).rgb; m[3]+=e; s[3]+=e*e; }
        float best=1e9; vec3 o=src;
        for(int q=0;q<4;q++){ vec3 mu=m[q]/n; vec3 v=abs(s[q]/n-mu*mu); float sg=v.r+v.g+v.b; if(sg<best){best=sg;o=mu;} }
        gl_FragColor=vec4(mix(src,o,k*0.9),1.);
      }`
  }));
}
const grade = new ShaderPass({
  uniforms: { tDiffuse: { value: null }, rush: { value: MOOD.rush ? 1 : 0 }, seed: { value: 0.37 }, res: { value: new THREE.Vector2(W, H) } },
  vertexShader: `varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
  fragmentShader: `uniform sampler2D tDiffuse; uniform float rush; uniform float seed; uniform vec2 res; varying vec2 vUv;
    float hs(vec2 p){ return fract(sin(dot(p, vec2(12.9898,78.233))+seed*91.3)*43758.5453); }
    void main(){ vec3 c=texture2D(tDiffuse,vUv).rgb;
      float l = dot(c, vec3(0.299,0.587,0.114));
      c = mix(vec3(l), c, 1.1);
      c *= mix(vec3(1.03,1.0,0.95), vec3(1.06,0.95,0.92), rush);
      // split tone: cool/teal shadows (day) or violet shadows (rush), warm highlights
      vec3 sh = mix(vec3(0.94,1.0,1.04), vec3(0.98,0.92,1.08), rush), hi = mix(vec3(1.04,1.01,0.95), vec3(1.07,0.98,0.9), rush);
      float lw = smoothstep(0.0, 0.9, clamp(l,0.,1.)); c *= mix(sh, hi, lw);
      vec3 cc = clamp(c, 0.0, 1.0); c = c + (cc*cc*(3.0-2.0*cc) - cc) * 0.18;
      float v = smoothstep(1.0, 0.3, distance(vUv, vec2(0.5))); c *= mix(0.8, 1.0, v);
      // film grain, stronger in mid-tones, scaled to resolution
      vec2 px = floor(vUv*res/max(1.,res.x/1600.));
      float g = (hs(px)+hs(px+17.3)-1.0) * mix(0.022, 0.032, rush) * (1.0 - abs(l*2.-1.)*0.6);
      c += g;
      gl_FragColor=vec4(c,1.); }`
});
composer.addPass(grade);
composer.addPass(new OutputPass());
function frame() { if (BLUR) renderMask(); if (PB || PAINT) renderDepth(); composer.render(); }

if (!ANIM) {
  scene.traverse(o => { if (o.userData.char) tagBlur(o); if (o.userData.note) tagBlur(o, true); });
  frame();
  log('rendered', ((performance.now() - t0) / 1000).toFixed(1));
  window.DONE = true;
} else {
  // ---- animated chase: build once, re-pose the crew per frame
  const FPS = +(P.get('fps') || 30), FR = +(P.get('frames') || 120);
  // the pig's path: eases up to speed, weaves gently between the planters and the canal verge
  const speed = (t) => 3.2 + 0.6 * Math.min(1, Math.max(0, t) / 1.2);
  const pathZ = (t) => -10.5 + 3.2 * t + 0.25 * Math.min(t, 1.2) ** 2 + (t > 1.2 ? 0.6 * (t - 1.2) : 0);
  const pathX = (t) => 1.25 + 0.42 * Math.sin(t * 1.35 + 0.4) + 0.12 * Math.sin(t * 3.1);
  const heading = (t) => Math.atan2(pathX(t + 0.05) - pathX(t - 0.05), pathZ(t + 0.05) - pathZ(t - 0.05));
  let chars = [], notes = [];
  for (let i = 0; i < 18; i++) { const n = C.banknote(); n.userData.note = true; n.visible = false; scene.add(n); notes.push(n); tagBlur(n, true); }
  const rng = (() => { let a = 7; return () => (a = (a * 16807) % 2147483647) / 2147483647; })();
  let spawned = 0, lastT = 0;
  const cam = { p: null, look: null };
  window.renderFrame = (i) => {
    const t = i / FPS, dt = 1 / FPS;
    for (const c of chars) scene.remove(c); chars = [];
    // Oinkers: stride rate follows speed (about 2.6 steps-cycles per second at full speed)
    const px = pathX(t), pz = pathZ(t), hd = heading(t);
    const turn = heading(t + 0.1) - heading(t - 0.1);
    C.setPhase(2 * Math.PI * 0.74 * (pathZ(t) - pathZ(0)));
    const pig = C.oinkers('run', { deed: true }); pig.position.set(px, 0, pz); pig.rotation.y = hd;
    pig.children[0].rotation.z += -turn * 1.6; // lean into turns
    // Vaultie: heavier waddle, follows the pig's real path ~1.5 s behind and slightly to the canal side
    const tv = t - 1.45;
    C.setPhase(2 * Math.PI * 0.92 * (pathZ(tv) - pathZ(-1.45)) + 1.1);
    const va = C.vaultie('chase'); va.position.set(pathX(tv) - 1.0, 0, pathZ(tv) + 0.3); va.rotation.y = heading(tv) * 0.8 + 0.1;
    for (const c of [pig, va]) { C.rimify(c, MOOD.rush ? 0xffb89a : 0xfff1dc, MOOD.rush ? 0.45 : 0.3); c.userData.char = true; scene.add(c); tagBlur(c); chars.push(c); }
    // cash flutters out of the coin slot in small bursts at foot strikes, then drifts down like leaves
    const want = Math.min(notes.length, Math.floor(Math.max(0, t - 0.3) * 4.2));
    while (spawned < want) { const n = notes[spawned++]; n.visible = true;
      n.position.set(px + (rng() - 0.5) * 0.2, 1.55, pz - 0.15);
      n.userData.v = new THREE.Vector3((rng() - 0.3) * 1.2, 1.6 + rng() * 1.2, speed(t) * 0.55 - rng() * 0.8);
      n.userData.ph = rng() * 6.28; n.userData.fr = 4 + rng() * 3; n.userData.spin = (rng() - 0.5) * 3; n.rotation.set(rng() * 3, rng() * 6, rng() * 3); n.userData.land = false; }
    for (const n of notes) if (n.visible && !n.userData.land) {
      const u = n.userData; const tt = t + u.ph;
      u.v.y -= 9.8 * dt; u.v.multiplyScalar(Math.exp(-3.2 * dt));                     // paper: strong drag, terminal ~3 m/s
      u.v.x += Math.sin(tt * u.fr) * 4.0 * dt; u.v.z += Math.cos(tt * u.fr * 0.7) * 2.0 * dt; // side-to-side flutter
      n.position.addScaledVector(u.v, dt);
      n.rotation.x = 0.6 * Math.sin(tt * u.fr) - 0.4; n.rotation.z = 0.5 * Math.cos(tt * u.fr * 0.8); n.rotation.y += u.spin * dt;
      if (n.position.y < 0.09) { n.position.y = 0.09; u.land = true; n.rotation.set(-Math.PI / 2 + (rng() - 0.5) * 0.2, n.rotation.y, 0); }
    }
    // camera: low tracking shot backing away, follows with a soft lag, small handheld sway
    const goalP = new THREE.Vector3(px * 0.35 - 0.55, 1.5, pz + 7.1);
    const goalL = new THREE.Vector3(px * 0.6, 1.35, pz - 6);
    if (!cam.p) { cam.p = goalP.clone(); cam.look = goalL.clone(); }
    cam.p.lerp(goalP, 1 - Math.exp(-6 * dt)); cam.look.lerp(goalL, 1 - Math.exp(-4 * dt));
    const sway = new THREE.Vector3(0.03 * Math.sin(t * 1.7) + 0.012 * Math.sin(t * 4.3), 0.02 * Math.sin(t * 2.3 + 1) + 0.01 * Math.sin(t * 7.1), 0);
    camera.position.copy(cam.p).add(sway); camera.lookAt(cam.look.clone().add(sway.multiplyScalar(0.5))); camera.updateMatrixWorld();
    if (bokeh) bokeh.uniforms.focus.value = camera.position.distanceTo(new THREE.Vector3(px, 1, pz));
    // motion blur along the pig's screen motion (it runs toward the camera and weaves)
    mbPass.uniforms.dir.value.set(0.003 + turn * 0.02, -0.0025);
    grade.uniforms.seed.value = (i * 0.137) % 1;
    frame();
    return ((performance.now() - t0) / 1000).toFixed(1);
  };
  window.DONE = true;
}
