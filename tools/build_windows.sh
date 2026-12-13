#!/usr/bin/env bash
# Exports a Windows build (debug, so the F1 panel works) and zips it.
# Usage: tools/build_windows.sh M1
cd "$(dirname "$0")/.." || exit 1
. tools/godot_env.sh
milestone="${1:-dev}"
title="$(sed -n 's/^GAME_TITLE,//p' data/strings/en.csv | tr -d ' \r')"
name="$title-$milestone-$(git rev-parse --short HEAD)"
out="build/$name"
rm -rf "$out" && mkdir -p "$out"
"$GODOT" --headless --path . --export-debug "Windows Desktop" "$out/$title.exe" || exit 1
[ -f "$out/$title.exe" ] || { echo "Export failed"; exit 1; }
# Lets the build find Steam when it is started outside Steam (app ID 480 for now).
cp steam_appid.txt "$out/"
PY="$(command -v python3 || command -v python)"
"$PY" -c 'import shutil,sys; shutil.make_archive(sys.argv[1], "zip", "build", sys.argv[2])' "$out" "$name"
ls -la "$out" "$out.zip"
