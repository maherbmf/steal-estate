# Steal Estate

A 2-6 player, real-time, free-for-all 3D property heist for Steam (Windows), built in Godot 4. Every card is an action: claim buildings, complete streets, charge tolls, crack safes and tackle thieves in a cartoon city of living money objects: **Oinkers** (piggy bank), **Vaultie** (walking safe), **Sackett** (money bag) and **Ching** (cash register).

## Status (13 Dec 2026)
Planning is done. Building has not started. The next step is the grey-box prototype (spec Phases 0-2).

## Start here
| File | For | What |
|---|---|---|
| `CLAUDE_BUILD_SPEC.md` | Claude | Single source of truth: rules, numbers, architecture, working style |
| `docs/PROTOTYPE_PLAN.md` | Claude | Detailed work order for the prototype: tools, milestones, tests, checkpoints |
| `docs/plan/Steal Estate - Game Plan v6.pdf` | Humans | Visual game plan (14 pages) |
| `docs/plan/Steal Estate - Full-detail Look (mock).pdf` | Humans | Look option mock (pending decision) |
| `docs/lookdev/` | Both | Still frames from the look mock. Also holds `chase_clip.mp4`, a 4 s, 30 fps animation test of the run cycle. |
| `tools/lookdev/` | Claude | three.js look-development scene that produced the mock images (reference only, not game code) |
| `tools/plan_pdf/` | Claude | Scripts that build the look mock PDF |

## Rules for this repository
- Nothing about the partners' business arrangements goes in this repository.
- Builds are never committed; they are published as GitHub Releases.
- Every third-party asset or addon is logged in `LICENSES.md` (created in task 0.2).
