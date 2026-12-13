# Decisions

Format: date | area | decision | why | who decided

| Date | Area | Decision | Why | Who |
|---|---|---|---|---|
| 2026-12-13 | Engine (T1) | Godot 4.8 stable, standard build, no 4.8.x patch exists yet | Newest stable; GodotSteam publishes 4.8 builds | Claude, per spec |
| 2026-12-13 | Steam (T1) | GodotSteam GDExtension 4.24 (Steamworks 1.65, needs Godot 4.4+), from Codeberg | Works in the normal editor, so no custom build for the humans; SteamMultiplayerPeer is built in | Claude, per plan 3.6 |
| 2026-12-13 | Steam | Only the Windows x64 and Linux x64 libraries are committed | Those are the only platforms used; keeps the repo small | Claude |
| 2026-12-13 | Dev machine | This session runs on the humans' Windows PC, not a Linux cloud container | Setup script supports both | Claude |
| 2026-12-13 | Movement | "One air-control jump" read as a single jump with steering in the air, no double jump. To confirm at CP1 | A double jump would let players climb the 2.0 m ledge the plan says must be unclimbable | Claude |
| 2026-12-13 | Movement | Starting values not in the spec: gravity 24, air control 0.6, coyote time 0.1 s, jump buffer 0.12 s, climb time 0.25 s, sprint usable again after 0.5 s recovered. Marked `_suggested` in rules.json | Needed to build it; tune at CP1 | Claude, not yet approved |
| 2026-12-13 | Camera | Starting values: 4.5 m back, 0.6 m over the shoulder, 1.5 m high, pitch -60 to +45 | Starting point for CP1 | Claude, not yet approved |
| 2026-12-13 | Builds | Test builds are debug exports so the F1 panel works; they are zipped in build/, not published | Publishing a release on a public repository needs the humans' OK | Claude |
