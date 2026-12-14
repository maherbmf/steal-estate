# Look-development scene for the v3 rules proposal (reference only)

Makes the concept pictures in `docs/plan/v3/`. Not game code. A changed copy of `tools/lookdev`, which still makes the older pictures.

New: `shops.js` (the stealable houses), the carrying pose in `chars.js`, shots `steal` and `play` in `world.js`, and `set=shops` and `set=street` in `main.js`.

1. Copy this folder to a folder named `look2/` inside an empty folder, and run `npm i three@0.170 playwright-core` in that empty folder.
2. Serve the parent folder: `python -m http.server 8765 --bind 127.0.0.1`.
3. Still: `node look2/shoot.js "shot=steal" out.png 1600 900` (add `&mood=rush` for dusk). Uses Microsoft Edge and the graphics card (Windows).
