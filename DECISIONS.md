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
| 2026-12-13 | Process | Built M2-M6 without waiting for the CP0-CP3 gates | The owner asked for the full prototype in one go; risk: network or feel problems found later mean rework | Owner |
| 2026-12-13 | Look (spec 19.4) | Look B (full detail) chosen and built now, although the plan said grey boxes only | Owner asked for finished graphics and picked B when asked. Longer Phase 3 art work and Look Gate still to come | Owner |
| 2026-12-13 | Art pipeline (spec 10.2) | Models are built by GDScript at run time, not exported from Blender | Blender is not installed on the dev PC and the humans would have had to run scripts by hand | Claude, not yet approved |
| 2026-12-13 | City layout | 8 vault slots at 45 degrees instead of 6 evenly spaced | Six even slots could not fit without overlapping blocks | Claude |
| 2026-12-13 | Netcode | Own message bus (Net.send) with host snapshots, instead of MultiplayerSpawner/Synchronizer | One path for ENet and Steam, and the lag simulator covers every message | Claude |
| 2026-12-13 | Netcode | Movement is decided by each client and sanity-checked by the host | Responsive movement; spec 7.1 | Claude, per spec |
| 2026-12-13 | Rules | Toll income goes to the owner's vault | Spec did not say | Claude, not yet approved |
| 2026-12-13 | Rules | Collector fee goes to the sender's carried cash when the drone returns | Spec did not say | Claude, not yet approved |
| 2026-12-13 | Rules | In debt, "safe-crack time halved" means half the lock stops | Simplest reading | Claude, not yet approved |
| 2026-12-13 | Rules | Toll Booth and Penthouse are played standing on your own completed street; The Big Job card is used up when started | Spec did not say | Claude, not yet approved |
| 2026-12-13 | Rules | Your own dropped items cannot be picked back up for 1 s; cash on land expires after 60 s; bridges stop floating items; Sudden Death ends after 120 s | Needed to make drops and endings work | Claude, not yet approved |
| 2026-12-13 | Rules | Tax Day cash lands 2.5 m from the victim and they cannot grab it for 1 s | At 0.8 m the victim picked it straight back up, so the card did nothing | Claude, not yet approved |
| 2026-12-13 | Rules | Rare drop weights: Big Job 3, Penthouse, Grapple, Stun Dart, Collector 2 each, Swap Meet 1 | Spec did not give them | Claude, not yet approved |
| 2026-12-13 | Numbers | Added values the spec lacked (interaction range, hit radii, zip and grapple speed, smoke throw distance); listed as _suggested in rules.json | Needed to build; tune in playtests | Claude, not yet approved |
| 2026-12-13 | UI | Pictures replace words wherever possible; card names, player names and one-word button labels stay | Owner asked for minimum reading | Owner |
| 2026-12-13 | Glue Trap | A rooted player cannot use a zip line or grapple (as with tackle) | The spec says rooted; rides escaped it | Not yet approved |
| 2026-12-13 | The Big Job | Expires 15 s after the thief breaks off a safe (owner approved); 45 s to start the next safe after a finished stage (`big_job.next_stage_s`) | An abandoned job blocked all later ones; 45 s leaves time to bank and walk back | 15 s: owner. 45 s: not yet approved |
| 2026-12-13 | Card pacing | Pick 1 of 2 cards every 20 s (10 s in Vault Rush); hand 5, start with 4; unpicked choices wait, they do not stack. Overrides spec 4 | First playtest: cards too fast, no strategy | Owner |
| 2026-12-13 | Money | Only Cash Bundles can be cashed; every owned building pays 0.5 / 1 / 1.5K (low / mid / high) every 20 s into the vault; none in sudden death. Overrides spec 4 | Cashing any card beat building | Owner asked; amounts not yet approved |
| 2026-12-13 | Gates | Build the full game now, before the network, fun and look gates have passed | Owner asked; risk of rework stated | Owner |
| 2026-12-13 | Card set | 23 new cards (39 total), built in one go instead of approval batches; one upgrade per building (Alarm counts); Quick Sale and Early Rent create cash | Owner asked for the full game | Cards, numbers and default set not yet approved |
| 2026-12-13 | Time trials | 3 courses, star targets and a 5 s alarm penalty as suggested in data/trials/courses.json | Spec 4.18 says courses are shown to the humans first | Not yet approved |
| 2026-12-13 | Shooting | Third-person shooter with health, death and respawn; each money character has its own weapon. Overrides spec 18 "no weapons" (still no blood or gore) | Owner asked | Owner; numbers not yet approved |
| 2026-12-13 | Look | Semi-realistic city with downloaded CC0 textures and sky; money-object characters kept | Owner: it looked like Roblox | Owner |
| 2026-12-14 | Rules | Rule set v3 replaces the card game (docs/RULES_V3.md), built in full without the grey-box test first | Owner: not balanced, not fun, not clear | Owner |
| 2026-12-14 | Look | World "stylish heist at dusk", interface "property paperwork", faces made from the building, same four characters but sharper | Owner: the toy version felt childish; picked from pictures | Owner |
| 2026-12-14 | Fonts | Windows' own fonts are used by name (Georgia, Courier New, Impact, Bahnschrift, Segoe Script), none are shipped | No download or licence needed. On Linux or Steam Deck other fonts would appear | Claude, not yet approved |
| 2026-12-14 | Netcode | The host sends changed fields only; positions go as packed numbers | 44 KB a second per player with six players was over budget | Claude |
| 2026-12-14 | Testing | Computer test players exist only behind --test-players, never in the menus | Standing decision: no bots | Claude, per owner |
| 2026-12-14 | Audio | Noir jazz in D minor and sounds modelled on real materials; bright toy sounds and the announcer are gone | Owner asked for more mature, rich and matching audio | Owner |
| 2026-12-14 | Graphics | Screen-space bounce light and volumetric haze, not full global illumination (SDFGI) | Compared on the same views: SDFGI cost 2.4 ms more and made the dusk muddy | Claude |
| 2026-12-14 | Graphics | Multisampling plus SMAA instead of temporal smoothing | No ghost trails behind fast characters and shops | Claude |
