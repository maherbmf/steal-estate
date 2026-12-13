# Decisions

Format: date | area | decision | why | who decided

| Date | Area | Decision | Why | Who |
|---|---|---|---|---|
| 2026-12-13 | Engine (T1) | Godot 4.8 stable, standard build, no 4.8.x patch exists yet | Newest stable; GodotSteam publishes 4.8 builds | Claude, per spec |
| 2026-12-13 | Steam (T1) | GodotSteam GDExtension 4.24 (Steamworks 1.65, needs Godot 4.4+), from Codeberg | Works in the normal editor, so no custom build for the humans; SteamMultiplayerPeer is built in | Claude, per plan 3.6 |
| 2026-12-13 | Steam | Only the Windows x64 and Linux x64 libraries are committed | Those are the only platforms used; keeps the repo small | Claude |
| 2026-12-13 | Dev machine | This session runs on the humans' Windows PC, not a Linux cloud container | Setup script supports both | Claude |
