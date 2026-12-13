# Sourced by the tool scripts: sets GODOT to a Godot 4.8 command line.
if [ -z "$GODOT" ]; then
  for candidate in \
    "$HOME/godot/4.8/Godot_v4.8-stable_win64_console.exe" \
    /c/Godot/Godot_v4.8-stable_win64_console.exe \
    "$HOME/godot/Godot_v4.8-stable_linux.x86_64" \
    "$(command -v godot || true)"; do
    if [ -n "$candidate" ] && [ -x "$candidate" ]; then GODOT="$candidate"; break; fi
  done
fi
[ -n "$GODOT" ] || { echo "Godot 4.8 not found. Run tools/setup/cloud_setup.sh or set GODOT."; exit 1; }
