# STEAL ESTATE: PROTOTYPE PLAN FOR CLAUDE (Sonnet)

Written 13 Dec 2026. This file tells a Claude coding session how to take Steal Estate from an empty repository to a **complete, networked, grey-box prototype** that the humans can play with friends on two Windows PCs. It is the work order. `CLAUDE_BUILD_SPEC.md` (repo root) remains the single source of truth for game rules, numbers, architecture and working style. If this plan and the spec disagree, the spec wins; tell the humans and fix this file.

---

## 0. Read this first

1. Read `CLAUDE_BUILD_SPEC.md` completely, especially sections 0A, 2, 3, 4, 5, 6, 7, 8, 9, 13 (Phases 0-2), 14, 15, 16 and 18.
2. Read this file completely.
3. If `PLAN.md` exists in the repo root, building has already started. Trust `PLAN.md`, `DECISIONS.md`, `CHANGELOG.md` and `KNOWN_ISSUES.md` over any status text here, and continue from the first unchecked task.
4. Run the environment setup in section 3 at the start of **every** session. The cloud container is fresh each time. Everything you installed last session is gone. Only the repository survives.

### 0.1 What "the prototype" means here
The prototype is **spec Phases 0, 1 and 2**: tool setup, movement, LAN and Steam multiplayer, the network proof, and the full grey-box game. That means all 16 cards, the city with canal and bridges, economy, ownership, tolls, heists with the dial lock, tackles, drops, Vault Rush, win conditions, results and rematch, a minimal HUD, placeholder sounds, the balance simulator and playtest logs. It ends when the game is ready for the **Fun Gate** (spec 3.4). The humans run that gate, not you.

Out of scope for this plan: Phase 3 and later (final art, toon shader, Blender pipeline, final sounds, Steam store page, cosmetics, modifiers, time trials). The look is still being decided (see `docs/plan/`). **Do not build final art.** Grey boxes and flat colours only, plus the simple placeholder shapes for the four characters (spec 2.2b).

### 0.2 Who you are working with
Two non-programmer humans with two Windows gaming PCs, two Steam accounts, GitHub Desktop and the Claude desktop app (spec section 2). They can install software, press Play in Godot, run a `.bat` file, play the game and describe what they see. They cannot read code. Plain language, numbered click-by-click steps, one question at a time, required actions at the end under **"Your turn"** (spec 3.2).

### 0.3 Never
Everything in spec section 18 applies. In particular: no bots as a game feature (test pilots are allowed **only** as a test tool, kept out of exported builds), no copying of existing games, no claiming something works without a human test, and no relying on memory for Godot or GodotSteam APIs. Also: **do not put business arrangements between the two partners in any file in this repository.** They are kept outside it on purpose.

---

## 1. Operating model: what you can verify, what only the humans can

You run in a Linux cloud container with **no GPU, no display, no audio, no Steam client and no second PC**. You can still do far more than write code blind:

| You can verify yourself (do it, every task) | Only the humans can verify (batch it into test cards) |
|---|---|
| Godot project opens and imports with **zero errors and warnings** (`--headless --editor --quit`) | How movement, camera and tackles **feel** |
| All GDScript parses; static typing warnings are clean | Steam lobby, invites, Steam networking (app ID 480) |
| Unit tests for every rule (headless) | Real internet play between two homes / a phone hotspot |
| **Networked integration tests**: a headless host plus 1-5 headless clients on localhost over ENet, driven by scripted test pilots, with state-hash desync checks and bandwidth logs | Whether the game is fun, readable and fair |
| The lag simulator presets, applied inside those integration tests | Gamepad feel and rumble |
| Screenshots of the grey-box city and HUD via software rendering under `xvfb-run` (optional but encouraged) | Anything audio |
| Windows `.exe` export builds from Linux | That the `.exe` runs on Windows |

Because of this split, **do not use the spec's one-task-then-wait loop (spec 3.1) literally** in this cloud session. Instead:

- Work through tasks **back to back**. For each task: build it, verify it automatically (section 6), commit it, then move on.
- Write the human test card for each task as you go into `docs/test_cards/<milestone>.md`. Do not wait for results between ordinary tasks.
- **Stop and hand over only at the checkpoints in section 5** (the humans must act there: install tools, test feel, test Steam, run a gate). At a checkpoint, give the summary, the Windows build, the batched test cards and a "Your turn" list, then end the session.
- When the humans come back with results, fix what they report first (log bugs in `KNOWN_ISSUES.md`), then continue.
- If a task is blocked on something only the humans can do (for example Steam), build it as far as possible behind the no-op fallback, mark it `[~] built, needs human test` in `PLAN.md`, and continue with the next task that does not depend on it.

---

## 2. Repository and Git workflow

- Repository: `maherbmf/steal-estate` (private). Default branch `main`.
- Work on `main` unless the humans say otherwise. The humans use GitHub Desktop to pull, so `main` must always open in Godot without errors.
- **One commit per task**, message format from the spec: `P<phase>.<task>: <what changed>` (for example `P2.7: Crowbar + dial lock behind LockType`). Push after every commit, so nothing is lost if the session ends.
- Never commit with failing tests. If you must stop mid-task, commit to a branch `wip/<task>` instead and say so in `PLAN.md`.
- `.gitignore`: ignore `.godot/` (the import cache) and `build/`. In Godot 4 the `*.import` sidecar files next to assets **are** committed. Check the current Godot docs on version control and start from the official Godot `.gitignore` template.
- `.gitattributes`: Git LFS for `*.glb *.blend *.wav *.ogg *.ttf *.otf *.mp4` and `*.png` over 1 MB (spec 3.3). In the cloud session, check that `git lfs` push works through the proxy with one small test file. If it does not, keep LFS rules in place, avoid adding LFS files from the cloud session (the prototype barely needs any), and note it in `KNOWN_ISSUES.md`.
- Root files to create in task 0.2 and keep current: `PLAN.md`, `DECISIONS.md`, `CHANGELOG.md`, `LICENSES.md`, `KNOWN_ISSUES.md` (spec 3.3).
- Existing folders you must keep: `docs/plan/` (the humans' plan PDFs and the look mock), `docs/lookdev/` and `tools/lookdev/` (the three.js look-development scene used for the look mock; reference only, not part of the game), `tools/plan_pdf/` (the scripts that build the plan PDFs).

---

## 3. Cloud environment setup (run at the start of every session)

Write this as `tools/setup/cloud_setup.sh` in task 0.1 (idempotent, safe to run twice) and run it first thing each session. It must:

1. **Godot 4.8 stable** (released 10 Dec 2026; check whether a 4.8.x patch release exists and prefer the newest 4.8.x patch, but do not jump to 4.9 mid-phase). Use the standard build, not .NET:
   ```bash
   GV=4.8-stable
   mkdir -p ~/godot && cd ~/godot
   curl -sL -o godot.zip "https://github.com/godotengine/godot/releases/download/$GV/Godot_v${GV}_linux.x86_64.zip"
   unzip -oq godot.zip && ln -sf ~/godot/Godot_v${GV}_linux.x86_64 /usr/local/bin/godot
   godot --headless --version   # expect 4.8.stable.official...
   ```
   GitHub release downloads work from the cloud container (verified 13 Dec 2026). The `github.com/.../releases` web pages and the GitHub API for repositories that are not attached are blocked. Use the direct `releases/download/<tag>/<file>` URLs, and `git ls-remote --tags` to list versions.
2. **Export templates** for the same version (needed for Windows builds):
   ```bash
   curl -sL -o tpl.tpz "https://github.com/godotengine/godot/releases/download/$GV/Godot_v${GV}_export_templates.tpz"
   mkdir -p ~/.local/share/godot/export_templates/4.8.stable
   unzip -oq tpl.tpz -d /tmp/tpl && cp -r /tmp/tpl/templates/* ~/.local/share/godot/export_templates/4.8.stable/
   ```
   (The folder name must match `godot --version`'s `4.8.stable` part. Check it.)
3. **First import:** `godot --headless --editor --quit --path .` so the `.godot/` cache exists before tests run.
4. **Python 3** with `numpy scipy soundfile` (placeholder sounds, balance simulator). `pip install` works.
5. **Optional rendering for screenshots:** `apt-get install -y xvfb mesa-utils libgl1-mesa-dri` then `xvfb-run -a godot --rendering-driver opengl3 --path . res://tests/screens/shot_city.tscn`. If it fails, skip screenshots; they are a bonus.
6. **GodotSteam** (task 0.6). Do not guess the setup. Read the current GodotSteam docs first: use web search / web fetch tools if you have them, otherwise clone `https://github.com/GodotSteam/GodotSteam` (cloning public repos works) and read its README and docs. Prefer the **GDExtension** version that installs as an addon into a standard Godot 4.8 editor, so the humans never need a custom editor build. Check:
   - that a release supports Godot 4.8;
   - how its **Steam MultiplayerPeer** is provided (built in, or a separate GDExtension/plugin);
   - which Steamworks SDK `.dll` files must ship next to the Windows `.exe`.
   Download the release asset with the direct URL, put it in `addons/godotsteam/`, log version, source and license in `LICENSES.md` and `DECISIONS.md`. If no 4.8-compatible GodotSteam exists yet, stop and ask the humans: either pin Godot to the newest version GodotSteam supports (recommended, since Steam is essential) or wait. Record the decision (spec T1).
7. Print a one-screen summary of installed versions. If any step fails, say exactly which, and continue with whatever does not need it.

**Blender is not needed for the prototype.** (When Phase 3 starts, `pip install bpy` gives Blender's Python module in the cloud. Verified: `bpy 5.3.1` installs from PyPI.)

---

## 4. Human (Windows) setup, written by you in task 0.1

Write `docs/SETUP_WINDOWS.md` and `tools/setup/check_tools.bat`. The `.bat` prints each tool's version or "MISSING" and saves the result to `setup_report.txt`, so the humans can paste it back. The guide covers, with official download links and click-by-click steps:

| Tool | Why | Notes |
|---|---|---|
| Godot 4.8 (standard, Windows 64-bit) | Run the game in the editor | Unzip to `C:\Godot\`, pin to taskbar. **Same exact version as the cloud.** |
| Git for Windows | Required by GitHub Desktop and LFS | Default options. |
| Git LFS | Large files | `git lfs install` once (the `.bat` can do it). |
| GitHub Desktop | Pull / commit / push | Sign in, clone `maherbmf/steal-estate` to `C:\Games\steal-estate`. |
| Steam | Steam tests (app ID 480) | Both PCs logged into **different** accounts that are Steam friends. |
| OBS Studio | Clips for gates and bug reports | One scene, game capture, record to MP4. |
| Python 3.12 | Running tool scripts locally (optional for prototype) | Tick "Add to PATH". |
| A gamepad (optional) | Gamepad tests | Xbox-style. |

Also include: how to open the project in Godot (Import, pick `project.godot`), how to press Play, where the Output panel is, how to copy red error text, how to run two copies of the game on one PC (Godot: Debug, Customize Run Instances, 2 instances), and how to unzip and run the Windows build from the Releases page or a shared zip.

---

## 5. Milestones and checkpoints

Copy spec section 13 Phases 0-2 into `PLAN.md` (task 0.2) as a checklist. Group them into these milestones. **Bold rows are checkpoints where you stop and hand over.**

| Milestone | Spec tasks | You deliver | Checkpoint (humans act) |
|---|---|---|---|
| M0 Foundation | 0.1, 0.2 | Setup scripts, Windows guide, project skeleton, autoloads, input map, docs, CI-like test runner | **CP0:** both PCs install tools, clone, open project with no errors, paste `setup_report.txt` |
| M1 Movement | 0.3, 0.4 | Controller, camera, test level, F1 tuning panel | **CP1:** feel rating 1-5 + complaints (repeat until at least 4/5). Ask spec D5 (mouse-first or controller-first) here. |
| M2 Multiplayer basics | 0.5, 0.6, 0.7, 1.1, 1.2, 1.3 | LAN host/join, Steam lobby + peer, tackle v1, request pattern, 20 Hz replication, lag simulator | **CP2:** LAN test, Steam invite test (twice), tackle fairness |
| M3 Network proof | 1.4, 1.5, 1.6, 1.7 | Lag-comp tackle, pickups + contention, disconnect handling, soak tooling | **CP3 = Network Gate:** 10 min over internet (one PC on phone hotspot), no desync, no crash |
| M4 Core loop | 2.1-2.6 | City from JSON, data files, characters + pocket card, match state machine, deck/hand, economy, claim/ownership/tolls | **CP4:** first "it's a game" test: 2 players claim, complete a street, pay tolls |
| M5 Heists and cards | 2.7-2.13 | Crowbar + dial lock, Deed item, all remaining cards, canal, one zip line, drops, Big Job | (no stop; test cards batched) |
| M6 Match complete | 2.14-2.19 | Win/net worth/Rush/results/rematch, comeback flags, HUD, placeholder sounds, balance simulator, playtest logs | **CP5:** full 9-minute matches, 2-6 players (they can run extra instances on one PC to fill seats), report |
| M7 Tuning | 2.20 | Data changes from playtests, decisions logged | **CP6 = Fun Gate** (spec 13, Phase 2) |

Gates are human decisions (spec 3.4). **Do not start M4 before the Network Gate passes.** You may still prepare data files and unit tests for M4 while waiting.

At every checkpoint deliver, in this order:
1. A 5-10 line plain-language summary of what is new.
2. The **Windows build** (section 7.4).
3. The batched test cards for the milestone (spec 15.1 format), most important first.
4. **"Your turn"**: a numbered list of exactly what the humans do, and what to send back.

---

## 6. Automated verification (build this in M0, use it on every task)

### 6.1 Test runner
- A small custom runner, no third-party test addon needed: `tests/run_all.gd` (extends `SceneTree`), run with
  `godot --headless --path . --script res://tests/run_all.gd`.
  It finds `tests/unit/test_*.gd`, calls every `test_*` method, prints `PASS/FAIL name: message`, and exits with code 1 on any failure.
- Assertion helpers in `tests/assert.gd`.
- Wrap it in `tools/test.sh` (cloud) and `tools/test.bat` (Windows).
- A second check in `tools/test.sh`: `godot --headless --editor --quit --path .` and fail if the output contains `ERROR` or `WARNING` lines (keep an allow-list file for known harmless engine messages, each with a comment why).

### 6.2 What gets unit tests (pure logic lives in plain `RefCounted` classes so it is testable without scenes)
Payments and debt, net worth, street completion and in-transit deeds, toll cooldowns, deck weighting (including "enabled streets only" and comeback flags), hand limit and Payday overflow, card target validation for all 16 cards, crack minigame validation (host-generated seed, client timestamps, latency tolerance), tackle hit rules (immunity, recovery, auto-hit while interacting), Vault Rush multipliers, win and tie-break rules, character perks, pocket-card eligibility, city JSON validation (every street has 3 slots, vault positions for each player count).

### 6.3 Network integration tests (the key tool for a session with one machine)
- `tests/net/net_test.gd`: launch with `godot --headless --path . -- --net-test=<scenario> --role=host|client --port=<p> --seed=<s>`.
- `tools/net_test.sh <scenario> <clients>` starts one host and N clients as background processes on localhost (ENet), waits, collects their logs and exit codes.
- **Test pilots** (`tests/net/pilot.gd`): scripted inputs, either random within rules or following a scenario script (for example: walk to building B3, claim it; tackle player 2). They feed the **same input interface** the real player uses, so the full networking path is exercised. Pilots live under `tests/` and are excluded from export presets (`exclude_filter="tests/*"`). They are never a game feature (spec 14.1).
- Every peer logs a **state hash** of host-replicated state (ownership table, cash, clock, hand counts) once per second. The script compares hashes across peers (allowing for the interpolation delay) and fails on a mismatch that persists for more than 2 seconds. That is the desync check.
- Log bandwidth per peer per second; fail if above the spec budget (under 30 KB/s per client at 6 players).
- Scenarios to keep green from M2 on: `connect_disconnect`, `move_soak_60s` (with each lag preset), `tackle_duel`, `pickup_contention`, `host_leaves`; from M4: `claim_and_toll`, `full_match_fast` (match timers scaled down by a test-only flag), `six_player_chaos`.
- Run the relevant scenarios after every networked task. Run all of them before each checkpoint.

### 6.4 Screenshot checks (optional)
`tests/screens/*.tscn` scenes that load the city or HUD, set a camera and save `user://shots/*.png` after 3 frames. Run under `xvfb-run` with `--rendering-driver opengl3`. Look at the images yourself to catch obvious layout mistakes before the humans do. Never call this a test of feel or look.

### 6.5 Definition of done per task (adapts spec 16 for this cloud setup)
- Unit tests and relevant net scenarios pass; editor import shows no new errors or warnings.
- Numbers in `data/`, strings in `data/strings/en.csv` behind `tr()`, no magic numbers (spec 6.3).
- Test card written into `docs/test_cards/`.
- `PLAN.md` ticked (`[x]` done and machine-verified, `[~]` built but waiting on human test, `[ ]` open), `CHANGELOG.md` line, commit pushed.
- Tasks only become fully done (`[x]` plus "human OK") after the humans confirm at a checkpoint.

---

## 7. Technical plan

Follow spec sections 6-9 exactly. The notes below make the prototype choices concrete.

### 7.1 Project settings
- Godot 4.8, Forward+ renderer (the prototype must still run in the editor on the humans' PCs; headless tests use the dummy renderer automatically).
- Physics: Jolt (check if it is the default in 4.8; set it explicitly in `project.godot` either way). Physics tick 60 Hz.
- Application name from `GAME_TITLE` only (spec 1, name note). Window title set from `tr("GAME_TITLE")`.
- Input map (task 0.2): move (WASD / left stick), look (mouse / right stick), jump, sprint, tackle, interact (hold), card select 1-7, card next/prev (scroll / bumpers), play card (LMB / RT), discard (hold), ping (later), pause, debug F1 (tuning), F3 (lag sim), F4 (net stats). Every action has both keyboard/mouse and gamepad bindings.

### 7.2 Autoloads (spec 6.2)
`Game`, `Net`, `SteamService`, `Rules`, `CardDB`, `Feedback` (stub now: logs events and plays placeholder sounds; full version is Phase 3), `Settings`, `Loc`, `Log`. Each starts as a stub with typed API and a header comment, then grows with its task.

### 7.3 Networking layout
- `scripts/net/net_transport.gd` (abstract), `enet_transport.gd`, `steam_transport.gd`. `Net` picks one from a launch flag (`--transport=enet|steam`, default steam when Steam is running, otherwise enet) and a menu toggle.
- `SteamService` wraps every GodotSteam call and has a **no-op fallback** so the game runs in the editor and in the cloud without Steam (spec 6.2). Nothing else touches the Steam singleton.
- Request pattern (spec 7.3) via a helper: `NetActions.request(&"claim", args)` → host validator → `apply_*` broadcast. Every RPC gets the comment required by spec 6.3.
- Movement: client-simulated, 20 Hz unreliable state send, host sanity checks (max speed with slack, teleport distance, vault barrier), 100 ms interpolation buffer for remote players (spec 7.1-7.2).
- Lag simulator (task 1.3): implemented in the transport layer as a delay/jitter/loss queue so it works for ENet and Steam. Presets: good (20 ms, 0 jitter, 0%), average (80 ms, 15 ms, 1%), bad (150 ms, 40 ms, 3%), terrible (250 ms, 80 ms, 8%). Overlay on F3.
- Lag-compensated tackle (task 1.4): host keeps a 200 ms ring buffer of each player's position at physics ticks and rewinds to the attacker's view time (max 150 ms) for the capsule sweep (spec 7.4).
- Spawners: `Players`, `Pickups`, `Projectiles` (darts, drone), `Effects` (smoke, glue) under `match.tscn`, all through `MultiplayerSpawner`.

### 7.4 Windows builds
- Export preset `Windows Desktop` (committed `export_presets.cfg`, no secrets in it). Excludes `tests/*`. Includes the GodotSteam/Steamworks DLLs and a `steam_appid.txt` with `480` next to the `.exe` (check the GodotSteam docs for the exact files).
- `tools/build_windows.sh` exports to `build/<Title>-<milestone>-<shortsha>/` and zips it, where `<Title>` is `GAME_TITLE` with spaces removed (read it from `data/strings/en.csv`; never hardcode the title).
- Publishing the zip:
  1. Preferred: create a **GitHub Release** on `maherbmf/steal-estate` for each checkpoint (tag `proto-M<n>-<date>`) with the zip attached. Try `gh release create` (or the GitHub API for this repo) from the session. If the session has no permission to create releases, say so once and use option 2.
  2. Fallback: the humans export in their own editor: Project, Export, Windows Desktop, Export Project (give the exact clicks; the first time they also need to install the export templates via Editor, Manage Export Templates, Download and Install).
- Never commit builds to Git.

### 7.5 Data files (task 2.2; create `rules.json` early in M1 for movement numbers)
`data/rules.json` must hold **every** number from spec section 4. Use these keys (values from the spec; values marked *(suggested)* in the spec stay marked with a `"_note"` field so nobody mistakes them for approved values):

```
match: { players_min: 2, players_max: 6, warmup_s: 5, main_s: 450, rush_s: 90 }
win: { streets_to_win: 3, street_bonus_k: 5, carried_cash_factor: 0.5 }
hand: { limit: 7, start_size: 5, start_deeds: 2, start_cash_bundles: 1 }
draw: { interval_s: 6, rush_interval_factor: 0.5 }
drop: { interval_s: 45, warning_s: 5, pickup_hold_s: 0.5, rush_interval_s: 30 }
cash_bundle: { values: [1, 2, 5], weights: [5, 3, 1] }
economy: { bag_steps_k: [1, 5, 10], heavy_threshold_k: 10, heavy_sprint_penalty: 0.08, debt_s: 20 }
claim: { hold_s: 1.5 }
tiers: { low: { deed_k: 2, toll_k: 1.0 }, mid: { deed_k: 3, toll_k: 1.5 }, high: { deed_k: 4, toll_k: 2.0 } }
toll: { passive_cooldown_s: 10, booth_duration_s: 30, booth_interval_s: 2, rush_multiplier: 2, penthouse_bonus: 0.5, rent_hike_multiplier: 2 }
crack: { start_hold_s: 1.0, stops: 3, zone_deg: 40, zone_shrink_deg: 6, miss_penalty_s: 1.5, owner_alert_delay_s: 2.0, rush_time_factor: 0.75, alarm_reveal_s: 8, latency_tolerance_ms: 120 }
deed_item: { sprint_penalty: 0.10, return_s: 10 }
big_job: { stages: 3, stops_per_stage: 2, resume_window_s: 15 }
swap_meet: { hold_s: 2.0 }
alarm: { install_hold_s: 1.0, max_per_building: 1 }
glue_trap: { root_s: 3.0, life_s: 60, visible_m: 6, max_active: 2 }
smoke_bomb: { radius_m: 6, duration_s: 8 }
grapple: { charges: 3, range_m: 18 }
stun_dart: { speed_mps: 30, range_m: 25 }
collector: { fee_k: 5, speed_factor: 1.15, timeout_s: 15 }
tax_day: { drop_k: 2 }
payday: { draw: 2, overflow: 1 }
tackle: { lunge_m: 4, lunge_s: 0.25, knockdown_s: 1.5, cash_drop_frac: 0.5, miss_recovery_s: 0.8, cooldown_s: 3.0, immunity_s: 1.0, rewind_max_ms: 150 }
move: { run_mps: 6.0, sprint_mps: 8.5, stamina_s: 5, stamina_regen_s: 3, regen_delay_s: 1, jump_m: 1.4, mantle_m: 1.6, accel_s: 0.15, stop_s: 0.1, camera_fov: 75 }
canal: { swim_mps: 3.0, deed_return_s: 15, cash_float_s: 20, current_mps: 0.6 }     // swim/deed/cash are "suggested" in the spec; current_mps is new and also suggested
deck: { weights: { deed: 30, cash_bundle: 18, toll_booth: 8, rent_hike: 4, collector: 4, tax_day: 3, crowbar: 9, swap_meet: 3, alarm: 6, glue_trap: 4, smoke_bomb: 3, grapple: 3, stun_dart: 3, payday: 3, penthouse: 2 } }
comeback: { announce_drops: true, wanted_marker: false, last_place_crowbar: 0, deed_finish_weight: false }
robbery: { insurance_k: 0, revenge_card: false, revenge_marker_s: 0 }
controls: { smart_play: false }
lobby: { modifiers: "off" }          // modifiers are Phase 4; keep the key, default off in the prototype
net: { send_hz: 20, interp_ms: 100, reconnect_window_s: 30 }
```
Rules are loaded by `Rules` with typed getters (`Rules.f(&"tackle.knockdown_s")`). Card files go in `data/cards/<id>.json` per spec 8.1, one for each of the 16 prototype cards (spec 5). Characters go in `data/characters/<id>.json` with perk effect ids: `oinkers: speed_bonus_when_empty 0.06`, `vaultie: knockdown_s 1.0`, `sackett: tackle_cash_drop_frac 0.3`, `ching: cash_card_bonus_k 1`. Strings go in `data/strings/en.csv` (English only).

### 7.6 Grey-box city (task 2.1): starting layout, tune in playtests
Build it from `data/cities/cartoon_downtown.json` (spec 8.3). The spec fixes the topology. These sizes are a starting proposal; log them in `DECISIONS.md` as "starting values".

- Origin at the plaza centre. Plaza island: square 30 × 30 m, clock tower box 6 × 6 × 20 m in the middle (drop point at its foot).
- Canal moat: a square ring 10 m wide around the island (inner edge 15 m from centre, outer edge 25 m). Water surface 1 m below street level; ladders every 15 m on both walls.
- 4 bridges, 6 m wide, on the N/E/S/W axes.
- 4 blocks, one per quadrant, centred at (±48, ±48), each 36 × 36 m. Per spec 4.3 table: **top-left** = Gold Bar Blvd (inner, high) + Red Ink Rd (outer, low); **top-right** = Royalty Row (inner, mid) + Mint St (outer, low); **bottom-right** = Blue Chip Blvd (inner, high) + Greenback Ave (outer, mid); **bottom-left** = Rose Gold Way (inner, mid) + Copper Ct (outer, low). In each block, the inner street's 3 buildings line the two edges facing the canal and the outer street's 3 buildings line the two edges facing the map edge. Leave a 6 m alley through the middle of each block.
- Building box: 10 × 10 m footprint, height 6/9/12 m for low/mid/high tier (max 3 floors, no rooftops, spec 4.3). Street colour on a band and a sign with the street-name key. Each building has an `Interactable` door zone and a street boundary volume.
- Vaults at the map edge, all at the same distance from the plaza (about 68 m, which is 8 s at sprint; check the traversal targets in spec 4.3 with a pilot that measures the run). Use 6 vault slots evenly spaced on a circle and pick evenly spaced subsets for 2-5 players. Vault zone: 8 m radius, soft barrier for rivals.
- Player-count scaling (spec 4.3 table): 2 players → TL + TR blocks (4 streets); 3-4 → plus BR (6 streets); 5-6 → all 4 blocks (8 streets). Disabled blocks are hidden and blocked off, and the outer walls move in. One scene.
- Zip lines (task 2.11b): one grey line from the clock tower out to one bridge first (shared component), then the 4 diagonals in M7 if time allows.
- Use CSG or simple `MeshInstance3D` boxes with flat `StandardMaterial3D` colours. Colours come from tokens (street colours plus the spec palette). Add a big floating label over each building in debug builds (owner, street, deed value) to make testing easy.

### 7.7 Characters in the prototype (task 2.2b)
Placeholder meshes: Oinkers = sphere, Vaultie = box, Sackett = cone (teardrop), Ching = stepped box (spec 2.2b). Each has a small "face" plate so direction reads, a player-colour band plus a pattern decal (spec 10.1: never colour alone), and visible carried-cash bag (3 sizes) and Deed item sockets. Keep procedural motion minimal but alive: a sine bob and lean while running, squash on landing, a tumble on knockdown (cosmetic only, never affects collision, spec 4.11). Lobby: character select (duplicates allowed) and hidden pocket-card pick (eligible = cash value 3 or less and not drop-only), remembered between matches.

### 7.8 Card implementation notes
- All card plays go through `CardSystem` → effect script in `scenes/cards/` (spec 8.1 `effect`). Reuse effects with params. Planned effect scripts: `claim`, `spawn_cash`, `upgrade_street`, `draw_cards`, `street_buff`, `self_buff`, `drone_chase`, `all_rivals_drop`, `start_crack`, `big_job`, `swap`, `projectile`, `install_alarm`, `place_trap`, `throw_cloud`, `grapple`.
- Targeting modes by `target` field: building targets use the `Interactable` at the door (walk there, hold). `aimed` uses a camera ray and a simple reticle. `rival` opens a small radial with rival names in their colours. `ground` places at the feet. `thrown` uses a short arc preview.
- Card control is always manual (spec 4.4). Build the `controls.smart_play` flag but leave it off.
- Crack minigame (task 2.7): `LockType` interface (`begin(seed, params)`, `on_press(t)`, `is_done()`, `result()`), with `DialLock` as the only implementation. The host generates the seed and zones; the client sends press timestamps; the host validates with `crack.latency_tolerance_ms`. The UI is a plain 2D dial.
- The Big Job and map drops: drops are announced to everyone (`comeback.announce_drops`), with a 5 s beacon at the clock tower.
- Canal (2.11b): a swim state (slow, no sprint, no cards, no tackle). Carried cash turns into floating pickups that drift along the moat at `canal.current_mps`. A floating Deed item follows the dropped-deed rules with `canal.deed_return_s`.

### 7.9 HUD (task 2.16), functional and ugly on purpose
As spec 12.5, built from plain `Control` nodes:
- Top-left: street tracker (own 3 slots plus small rival rows), and the cash panel below it (carried in red with "unsafe", vault in mint).
- Top-centre: the clock. Alert banners go under it.
- Top-right: mini-map (top-down orthographic `SubViewport` or simple 2D shapes).
- Bottom-centre: the hand of cards as rectangles showing name, type colour and cash value, with the selected card raised.
- Bottom-right: tackle cooldown ring.
- At the target: hold-progress ring.
- Above characters: world-space name tag, cash bag and Deed icon.
- Minimum text height about 3% of screen height.

### 7.10 Placeholder sounds (task 2.17)
`tools/audio/generate_sounds.py` (numpy + soundfile) synthesizes the 10 most important events: claim_done, street_complete, cash_pickup, deposit, crack_hit, crack_miss, crack_success, alarm, tackle_hit, rush_start. Use simple tones in one key, 2-5 ms fades, peaks around -3 dBFS. Play them only through `Feedback.play(&"event")`. You cannot hear them: ask the humans to rate them at CP5.

### 7.11 Balance simulator and playtest logs (tasks 2.18, 2.19)
- `tools/balance/simulate.py` reads `data/rules.json`, `data/cards/*.json` and the city file. It simulates thousands of abstract matches for 2, 4 and 6 players with simple strategy policies (greedy claimer, thief, banker, random). It sweeps every character × pocket-card combination (spec 4.17). It reports in plain language: average time to first complete street, steal frequency, how often streets are never completed, win share per character and per pocket card, and match length distribution. It flags anything more than ±10% from fair share.
- Match logs: `user://matchlogs/<date>.json` with cards drawn/played/cashed, steals attempted/succeeded, tackles, time to first street, the winner's path, and a short text summary printed on the results screen. Add a "copy match summary" button so the humans can paste it to you.

---

## 8. Task list with acceptance checks (the detail you implement)

Use the spec's task ids. "Auto" = what you verify yourself. "Human" = what goes on the test card.

**M0**
- **0.1 Tool check.** `tools/setup/cloud_setup.sh`, `docs/SETUP_WINDOWS.md`, `tools/setup/check_tools.bat`; pin versions in `DECISIONS.md` (spec T1). *Auto:* the setup script runs cleanly twice. *Human (CP0):* both PCs paste `setup_report.txt` with no MISSING items.
- **0.2 Project skeleton.** `project.godot`, folder tree (spec 6.1), autoload stubs, input map, official `.gitignore`, `.gitattributes`, root docs, `PLAN.md` copied from spec 13 Phases 0-2 plus this plan's milestones, the test runner (6.1) with one sample test, `tools/test.sh` and `tools/test.bat`. *Auto:* editor import clean; tests pass. *Human:* each PC clones, opens and presses Play without red errors.

**M1**
- **0.3 Movement.** `scenes/player/player.tscn` (`CharacterBody3D`) with an explicit state machine (idle, run, sprint, jump, lunge, recovery, knocked_down, rooted, interacting, cracking, swimming). Movement numbers come from `Rules`. Third-person orbit camera with shoulder offset, collision (SpringArm3D) and FOV 75. Test level `scenes/world/test_level.tscn` with ramps, 1.0/1.6/2.0 m ledges, boxes and a 10 m sprint lane with distance markers. *Auto:* a pilot measures run/sprint speed (±3%), jump apex 1.4 m (±0.05) and mantle at 1.6 m but not at 2.0 m. *Human:* feel score plus complaints.
- **0.4 Tuning panel (F1).** Live sliders for the move numbers and camera distance. "Save" writes back to `data/rules.json` (editor and debug builds only). *Human:* feel at least 4/5. Repeat 0.4 until it passes; record D5.

**M2**
- **0.5 LAN.** Main menu stub with Host/Join(IP). ENet. Two capsules with interpolation. *Auto:* `connect_disconnect`, `move_soak_60s`. *Human:* two PCs on the same network; both see smooth movement.
- **0.6 Steam lobby.** `SteamService` (init, callbacks pumped each frame, lobby create/join, invite overlay, rich presence stub), `steam_transport.gd`, `steam_appid.txt` = 480. *Auto:* the game still runs with Steam absent (fallback). *Human:* a Steam friend invite works twice in a row on two PCs.
- **0.7 First tackle.** Lunge, host hit check, knockdown state, a dropped test item, immunity, miss recovery, cooldown ring. *Auto:* `tackle_duel` scenario: hits register on the host and every peer agrees. *Human:* fairness on both sides; log it in `DECISIONS.md`.
- **1.1** Request/apply helper plus unit tests for validation paths. **1.2** 20 Hz replication, interpolation buffer, host sanity checks (with a test that cheating pilots get corrected). **1.3** Lag simulator plus F3 overlay with the four presets. *Auto:* soak at all presets without desync.

**M3**
- **1.4** Lag-compensated tackle. *Auto:* `tackle_duel` at every preset; the hit rate for a scripted "should hit" lunge stays at least 95% up to "bad". **1.5** Pickups through the spawner; `pickup_contention` (exactly one winner, everyone agrees). **1.6** Disconnect, 30 s reconnect window, host leaves cleanly to the lobby with a message. **1.7** Soak tooling: `tools/soak.bat` for the humans (host + join over Steam, 10 minutes) and a bandwidth/ping log written to `user://`. *Human (Network Gate):* 10 minutes over the internet, one PC on a phone hotspot, no desync, no crash, fair-feeling at "average".

**M4 (after the Network Gate)**
- **2.1** City loader plus the grey city (7.6) with player-count scaling. *Auto:* the JSON validator; a pilot runs vault→plaza in 8 s ±1 at sprint; screenshot. **2.2** `Rules` and `CardDB` with all data files. *Auto:* every card loads and validates. **2.2b** Characters, perks, lobby select, pocket card. *Auto:* perk unit tests. **2.3** Match state machine plus clock replication. *Auto:* `full_match_fast`. **2.4** Deck and hand (timer draw, starting hand, select, cash at own vault, discard) with a hand UI. **2.5** Economy (carried/vault, bag sizes, payments carried-first, debt). **2.6** `Interactable`, Deed claim, ownership, street completion banner and glow, passive tolls. *Auto:* `claim_and_toll`. *Human (CP4):* two players claim, complete a street, see tolls.

**M5**
- **2.7** Crowbar, `LockType` + `DialLock`, Deed item carry/drop/return/bank, owner alert after 2 s, in-transit rule. *Auto:* crack validation tests including latency tolerance; a heist scenario. **2.8** Alarm, Glue Trap. **2.9** Toll Booth, Rent Hike, Payday, Cash Bundle, Penthouse. **2.10** Collector drone (host-moved, chases, fails at the target's vault or after a timeout), Tax Day. **2.11** Smoke Bomb (also silences alerts inside it), Grapple, Stun Dart. **2.11b** Canal swim and floating items; one zip line (host-authoritative ride, fixed path). **2.12** Swap Meet (radial to pick your deed). **2.13** Map drops with beacon, The Big Job (3 stages, resume window). *Auto:* one scenario per card in `tests/net/scenarios/`, all green with 3 peers at "average".

**M6**
- **2.14** Instant win (3 streets), timed win by net worth, tie-breaks, Vault Rush (all multipliers, lighting cue, plaza drops every 30 s), plain results screen, one-click rematch keeping lobby, characters and pocket cards. **2.15** Comeback flags (announced drops on; the others built but off). **2.16** HUD (7.9). **2.17** Placeholder sounds (7.10). **2.18** Balance simulator (7.11) with a plain-language report in `docs/balance/latest.md`. **2.19** Playtest instrumentation (7.11). *Human (CP5):* full matches with 2, 3-4 and 5-6 players (extra instances on one PC fill seats), report confusion, bugs and fun moments.

**M7**
- **2.20** Tuning rounds: change data only, log every change in `DECISIONS.md` with the reason, rerun the simulator. *Human:* the **Fun Gate** (spec 13). If it fails, propose the three cheapest rule changes (spec 3.4).

---

## 9. Human checkpoint script (what you say at each stop)

```
WHAT'S NEW (milestone Mx)
- 3-6 plain bullets

DOWNLOAD
- Windows build: <release link or the export steps>
- Or in GitHub Desktop: Fetch origin, then Pull

TESTS (most important first)
<test cards from docs/test_cards/Mx.md>

YOUR TURN
1. ...
2. ...
Send back: the filled test cards, setup_report.txt (if asked), any red error text, clips of anything odd.
```

---

## 10. Questions to raise at the right time (from spec 17; do not decide them yourself)

- **D5** mouse-first or controller-first default tuning: ask at CP1.
- **T1** exact Godot + GodotSteam versions: decide in task 0.1, but ask the humans if Godot must be pinned below 4.8 for GodotSteam.
- **T7** voice chat fallback: not in the prototype; note any GodotSteam voice findings in `DECISIONS.md` for later.
- **Look direction:** `docs/plan/Steal Estate - Full-detail Look (mock).pdf` is a look option the humans are still deciding on. Option B (full detail) is recommended there. It affects Phase 3 and later, **not** the grey-box prototype. Do not start any of it unless the humans ask.
- Anything else that comes up: ask one question at a time with options, recommended option first (spec 19.2).

---

## 11. Session hygiene

- Start: run `tools/setup/cloud_setup.sh`, then `tools/test.sh`. Read `PLAN.md`, `KNOWN_ISSUES.md` and the latest `docs/test_cards/` results the humans sent.
- During: commit and push after every task. Keep each script under about 300 lines (spec 6.3). Check the Godot docs for any API you are not sure of (search the web if you can; otherwise read the class reference with `godot --doctool` into a temp folder and grep it, since `--doctool` dumps the exact API of the installed version).
- End: make sure `main` imports cleanly and tests pass. Update `PLAN.md`, then post the checkpoint message (or a short progress note if you stop between checkpoints, saying where the next session should resume).
- Honesty: say "this should work; please test X" for anything you could not verify. Never fake test results. If something is blocked, say what and why in one line, and carry on with what is not blocked.
