# Steal Estate

A 2-6 player, free-for-all 3D heist for Steam (Windows), built in Godot 4. You steal your friends' shops: the whole building, on your head, while it screams. Bring it home and it pays rent. Three days, rent doubles every day, most money wins.

## Status (14 Dec 2026)
The whole game is built on rule set v3. It has been played only by computer test players. Next: real people, then tuning. See `PLAN.md` and `KNOWN_ISSUES.md`.

## Start here
| File | What |
|---|---|
| `docs/RULES_V3.md` | The rules, why they are like this, and the look |
| `data/rules.json` | Every gameplay number |
| `CLAUDE_BUILD_SPEC.md` | Architecture, networking and working style |
| `PLAN.md`, `DECISIONS.md`, `KNOWN_ISSUES.md`, `CHANGELOG.md` | State of the project |
| `docs/launch/` | Store page, trailer and release guides |

## Tools
| Command | What |
|---|---|
| `tools/test.sh` | Unit tests |
| `tools/net_all.sh` | Every online test on one computer |
| `tools/balance/play.sh 60` | Balance table from computer-played matches |
| `tools/look/play.sh --test-players=3` | Plays the game by itself and saves pictures |
| `tools/build_windows.sh` | Windows build |
| `tools/models_v3/export.sh` | Rebuilds shops and town |

## Rules for this repository
- Nothing about the partners' business arrangements goes in this repository.
- Builds are never committed; they are published as GitHub Releases.
- Every third-party asset or addon is logged in `LICENSES.md`.
