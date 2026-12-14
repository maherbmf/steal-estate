#!/usr/bin/env bash
# The whole game played by itself, with pictures in build/look/play_*.png. Leaves your own profile alone.
# Usage: tools/look/play.sh [--only=menu,lesson,lobby,match] [--test-players=3]
cd "$(dirname "$0")/../.." || exit 1
. tools/godot_env.sh
mkdir -p build/look; rm -f build/look/play_*
timeout 240 "$GODOT" --path . --resolution 1920x1080 --script res://tools/look/play.gd -- --rehearsal "$@" > build/look/play_log.txt 2>&1
grep -E "SHOT|SCRIPT ERROR|PLAY DONE" build/look/play_log.txt
python - <<'P'
from PIL import Image
import glob, os
f = sorted(glob.glob('build/look/play_*.png'), key=os.path.getmtime)
for page in range(0, len(f), 6):
    part = f[page:page + 6]
    im = Image.new('RGB', (1800, 506 * ((len(part) + 1) // 2)))
    for i, n in enumerate(part):
        im.paste(Image.open(n).convert('RGB').resize((900, 506), Image.LANCZOS), ((i % 2) * 900, (i // 2) * 506))
    im.save('build/look/play_sheet%d.jpg' % (page // 6), quality=88)
    print('sheet', page // 6, [os.path.basename(n)[5:-4] for n in part])
P
