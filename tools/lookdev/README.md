# Look-development scene (reference only)

Code-generated three.js scene used to make the look mock images and the chase test clip. It is **not** game code. The game is built in Godot (see `docs/PROTOTYPE_PLAN.md`). Keep it as a visual reference for Phase 3: proportions, materials, palette, the town layout feel and the procedural run cycle.

Run (Linux, Node 22, Playwright with Chromium):
1. `npm i three@0.170 playwright` in a folder that has this one as a subfolder `look2/` (the import map in `scene.html` expects `node_modules/three` next to it).
2. Serve the parent folder: `python3 -m http.server 8765 --bind 127.0.0.1`.
3. Still: `node shoot.js "shot=hero" out.png 3200 1800` (shots: hero, crew, street, p0-p3, win, studio; add `&mood=rush` for dusk).
4. Clip frames: `node anim.js "" frames 1280 720 120`, then `ffmpeg -framerate 30 -i frames/f%03d.png -c:v libx264 -pix_fmt yuv420p clip.mp4`.

Rendering uses SwiftShader (software), so it is slow: about 30-60 s per 3200 px still and about 10 s per 720p frame.
