#!/usr/bin/env bash
# Pictures of the town in build/look/, plus one sheet. Usage: tools/look/shoot.sh [--look=golden] [--players=6] [--shots=street,lots]
cd "$(dirname "$0")/../.." || exit 1
. tools/godot_env.sh
mkdir -p build/look; rm -f build/look/*.png
timeout 150 "$GODOT" --path . --resolution 1600x900 --script res://tools/look/shoot.gd -- "$@" > build/look/log.txt 2>&1
grep -E "built|draws|SHADER|stage.gd|town_builder|daylight" build/look/log.txt | head -30
python - <<'P'
from PIL import Image
import glob, math
f = sorted(glob.glob('build/look/*.png'))
if f:
    rows = math.ceil(len(f) / 2)
    im = Image.new('RGB', (1920, 540 * rows))
    for i, n in enumerate(f):
        im.paste(Image.open(n).convert('RGB').resize((960, 540)), ((i % 2) * 960, (i // 2) * 540))
    im.save('build/look/sheet.jpg', quality=88)
P
