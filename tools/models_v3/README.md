# Toy models

Makes every file in `assets/models/toy/` from code: houses with five moods, town houses, clock tower, props.

1. Copy this folder into an empty folder and run `npm i three@0.170` next to it.
2. `node models_v3/export.mjs <project>/assets/models/toy`
3. Open the project in Godot once so that it imports the files.

Colours are stored in the corners of the shapes; the finish names (gloss, matte, metal, leaf, glow) get their materials in `scripts/art/toy_models.gd`.
Pictures of the result with the game's own renderer: `tools/look/shoot.gd`.
