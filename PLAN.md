# Plan and progress

Marks: `[x]` done and checked by Claude · `[~]` built, waiting for a human test · `[ ]` open.
Copied from spec section 13 (Phases 0-2) and grouped by the milestones in docs/PROTOTYPE_PLAN.md.

## M0 Foundation (checkpoint CP0)
- [~] 0.1 Tool check. Human: both PCs paste setup_report.txt with no MISSING items.
- [~] 0.2 Project skeleton. Human: both PCs open the project and press Play with no red errors.

## M1 Movement (checkpoint CP1)
- [~] 0.3 Movement. Human: feel at least 3/5, complaints listed.
- [~] 0.4 Movement tuning, F1 panel. Human: feel at least 4/5. Record D5.

## M2 Multiplayer basics (CP2)
- [~] 0.5 LAN multiplayer
- [~] 0.6 Steam lobby
- [~] 0.7 First tackle
- [~] 1.1 Client-request pattern
- [~] 1.2 Movement replication at 20 Hz
- [~] 1.3 Lag simulator

## M3 Network proof (CP3 = Network Gate)
- [~] 1.4 Lag-compensated tackle
- [~] 1.5 Carried objects and pickups
- [~] 1.6 Disconnect and reconnect
- [~] 1.7 Soak test
- [ ] **Network gate** (humans). The owner asked for the whole prototype at once on 2026-12-13, so M4-M6 were built before it.

## M4 Core loop (CP4)
- [~] 2.1 City loader and grey city
- [~] 2.2 Rules, CardDB, data files
- [~] 2.2b Characters, perks, pocket card
- [~] 2.3 Match state machine
- [~] 2.4 Deck and hand
- [~] 2.5 Economy
- [~] 2.6 Claiming, ownership, tolls

## M5 Heists and cards
- [~] 2.7 Crowbar and dial lock
- [~] 2.8 Alarm, Glue Trap
- [~] 2.9 Toll Booth, Rent Hike, Payday, Cash Bundle, Penthouse
- [~] 2.10 Collector drone, Tax Day
- [~] 2.11 Smoke Bomb, Grapple, Stun Dart
- [~] 2.11b Canal and zip line
- [~] 2.12 Swap Meet
- [~] 2.13 Map drops and The Big Job

## M6 Match complete (CP5)
- [~] 2.14 Win conditions, Vault Rush, results, rematch
- [~] 2.15 Comeback flags
- [~] 2.16 Minimal HUD
- [~] 2.17 Placeholder sounds
- [x] 2.18 Balance simulator (rough model; see docs/balance/latest.md)
- [~] 2.19 Playtest instrumentation

## M7 Tuning (CP6 = Fun Gate)
- [ ] 2.20 Tuning rounds
- [ ] **Fun gate** (humans)

## Extra: full-detail look (asked for on 2026-12-13)
- [~] Code-built city, water, sky, characters, items, effects, menus and HUD (look B). Human: judge the look and check speed on both PCs.

## Full game (asked for on 2026-12-13, gates skipped by the owner)
- [x] Cards to 39, second city, time trials, settings, audio, launch documents
- [x] Online lobby, match twists, pings, voice, profile and cosmetics, safe types
- [x] Third-person shooting and semi-realistic look
- [ ] Play it with real people and tune it
- [ ] Steam app, store page and real Steam tests (owner)
