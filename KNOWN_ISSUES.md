# Known issues

- **Repository visibility:** `maherbmf/steal-estate` is public; the plan says private. The humans decide (GitHub, Settings, Danger Zone, Change visibility).
- **Cloud setup on Linux is untested:** `tools/setup/cloud_setup.sh` has only been run on Windows so far.
- **Gamepad is untested:** bindings exist, but no controller has been tried.
- **Feel is untested:** no human has played the movement yet.
- **Steam is untested against real Steam (task 0.6):** `scripts/autoload/steam_service.gd` has only been compiled and run headless with a fake Steam object. Two PCs with two friend accounts must check: start-up with Steam open and closed, hosting a friends-only lobby, the overlay invite window, accepting an invite (from the menu and from inside another game or lobby), an actual match over Steam, and the invite working twice in a row.
- **Steam invite with the game closed cannot be tested on app ID 480:** Steam would start Spacewar, not this game. `+connect_lobby` can only be tried by adding it to the launch by hand until the game has its own app ID.
- **The overlay may be missing when run from the Godot editor:** then the Invite button does nothing (a line is written to the log). Try the exported build, added to Steam as a non-Steam game if needed.
- **Balance (rough model, not playtests):** docs/balance/latest.md suggests the Ching character is far too strong and that cashing cards beats building streets. No numbers were changed; decide after real matches.
- **Network gate not yet passed:** internet play over Steam has never been tried.
- **The look is unjudged:** built to option B but paler and flatter than the mock. No painted textures, no victory moves, legs have no knees.
- **Speed is measured on one PC only:** about 227 frames per second in practice at 1080p on a GTX 1080. Unknown on weaker PCs; the "low" quality setting has not been tried on one.
- **Some text is slightly under the minimum size** (card names, lobby tiles, safe dial numbers), and hints for cracking and claiming name keyboard keys even on a gamepad.
- **Pictures may need learning:** nobody new has tried them. Some (street, dial, debt icons) may not be obvious, and the in-match card descriptions are no longer written anywhere except as short lines in Help.
- **Disconnected players:** a carried Deed stays with the frozen body for up to 30 s, and someone holding 3 streets can still win during that window.
- **Cheating:** a modified client could backdate its safe-dial presses or ignore glue and knockdown movement limits.

## Shooting, new look and full-game features (13 December 2026)
- The tackle accuracy network test on a bad connection is borderline: one run landed 23 of 25 (needs 95%), the rerun passed.
- Weapon numbers, respawn and protection times, and health regeneration have not been tried by people.
- Not tested: gamepad, how the sounds sound, shooting with a slow connection, real Steam, voice chat with a person.
- Custom key bindings saved before shooting may still have "play card" on left mouse; reset them in Settings.
- Open squares look flat and empty; character faces and gloves still look like toys.
- Tabletop Town has the new materials but was not redesigned.
