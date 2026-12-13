#!/usr/bin/env bash
# Installs what a Claude session needs: Godot 4.8 + export templates, Python packages,
# and checks GodotSteam. Safe to run twice. Works on Linux and in Git Bash on Windows.
set -u
cd "$(dirname "$0")/../.." || exit 1
GV=4.8-stable
TEMPLATE_VERSION=4.8.stable
BASE="https://github.com/godotengine/godot/releases/download/$GV"
ROOT="$HOME/godot"
GSV=4.24
GS_URL="https://codeberg.org/godotsteam/godotsteam/releases/download/v$GSV-gde/godotsteam-$GSV-gdextension-plugin-4.4.zip"
failed=""

case "$(uname -s)" in
  MINGW*|MSYS*) OS=windows; HOME_DIR="$ROOT/4.8"; ZIP="Godot_v${GV}_win64.exe.zip"
    BIN="$HOME_DIR/Godot_v${GV}_win64_console.exe" ;;
  *) OS=linux; HOME_DIR="$ROOT"; ZIP="Godot_v${GV}_linux.x86_64.zip"
    BIN="$HOME_DIR/Godot_v${GV}_linux.x86_64" ;;
esac
mkdir -p "$HOME_DIR" "$ROOT/dl/engine"

fetch() { # file
  local file="$ROOT/dl/engine/$1"
  [ -f "$file" ] || curl -sfL --retry 3 -o "$file" "$BASE/$1" || return 1
  [ -f "$ROOT/dl/engine/SHA512-SUMS.txt" ] || curl -sfL -o "$ROOT/dl/engine/SHA512-SUMS.txt" "$BASE/SHA512-SUMS.txt"
  (cd "$ROOT/dl/engine" && grep " $1\$" SHA512-SUMS.txt | sha512sum -c --quiet -) || { rm -f "$file"; return 1; }
}

if [ ! -x "$BIN" ]; then
  if fetch "$ZIP"; then unzip -oq "$ROOT/dl/engine/$ZIP" -d "$HOME_DIR"; chmod +x "$BIN"; else failed="$failed godot"; fi
fi
[ "$OS" = windows ] && touch "$HOME_DIR/_sc_" # self-contained: templates live next to Godot

if [ "$OS" = windows ]; then TPL="$HOME_DIR/editor_data/export_templates/$TEMPLATE_VERSION"
else TPL="$HOME/.local/share/godot/export_templates/$TEMPLATE_VERSION"; fi
if [ ! -f "$TPL/windows_debug_x86_64.exe" ]; then
  if fetch "Godot_v${GV}_export_templates.tpz"; then
    mkdir -p "$TPL"
    unzip -oqj "$ROOT/dl/engine/Godot_v${GV}_export_templates.tpz" 'templates/version.txt' 'templates/windows_*x86_64*' 'templates/linux_*x86_64*' -d "$TPL"
  else failed="$failed templates"; fi
fi

# GodotSteam is committed in addons/; this only restores it if it is missing.
if [ ! -f addons/godotsteam/godotsteam.gdextension ]; then
  work="$(mktemp -d)"
  if curl -sfL --retry 3 -o "$work/gde.zip" "$GS_URL" && unzip -oq "$work/gde.zip" -d "$work/x"; then
    mkdir -p addons/godotsteam
    (cd "$work/x/addons/godotsteam" && cp -r editor win64 linux64 godotsteam.gdextension godotsteam_plugin.gd* plugin.cfg license.md readme.md "$OLDPWD/addons/godotsteam/")
  else failed="$failed godotsteam"; fi
fi

PY="$(command -v python3 || command -v python)"
"$PY" -c 'import numpy, scipy, soundfile' 2>/dev/null || "$PY" -m pip install -q numpy scipy soundfile || failed="$failed python-packages"

[ -x "$BIN" ] && "$BIN" --headless --path . --editor --quit >/dev/null 2>&1 # first import

echo "----- versions -----"
echo "Godot:       $([ -x "$BIN" ] && "$BIN" --headless --version | head -1 || echo MISSING)  ($BIN)"
echo "Templates:   $([ -f "$TPL/windows_debug_x86_64.exe" ] && cat "$TPL/version.txt" || echo MISSING)"
echo "GodotSteam:  $(grep -o 'version="[^"]*"' addons/godotsteam/plugin.cfg 2>/dev/null || echo MISSING)"
echo "Python:      $("$PY" --version 2>&1)"
echo "Git LFS:     $(git lfs version 2>/dev/null || echo MISSING)"
[ -z "$failed" ] && echo "Setup complete." || { echo "FAILED:$failed"; exit 1; }
