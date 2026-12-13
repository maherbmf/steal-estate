# Changelog

- P0.1: tool setup script, Windows setup guide, tool check, versions pinned.
- P0.2: project skeleton, autoload stubs, input map, data files, test runner.
- P0.3: movement, camera, climbing, test floor, pause menu, Windows export.
- P0.4: F1 tuning panel with Save, Reset and Copy values.
- M2-M3: LAN and Steam hosting, message replication, lag simulator (F3), network numbers (F4), tackle with lag compensation, reconnect, soak tool, network tests.
- M4-M6: the city, four characters and perks, all 16 cards, heists, drops, Big Job, win conditions, Vault Rush, results, HUD, sounds, match logs, balance simulator.
- Look B: detailed city with water and evening light, animated characters, effects, card art, menus.
- Fix: Tax Day cash could be picked straight back up by its victim.
- How to play screen (main menu and pause menu). Fix: The Big Job no longer stays running when nothing is left to rob.
- Fewer words: picture strips and icons in How to play, HUD, alerts, menus, results and the floating signs.
- Guides: arrows over the doors the selected card works on, a marker on your vault while you carry cash or a Deed, and a landing ring for smoke, dart and grapple.
- Settings screen (volume, mouse and stick speed, invert Y, fullscreen, vsync, quality, less motion) with a Copy log button for bug reports.
- Fixes: bad or malformed messages from a player can no longer cause errors on the host; picking up a dropped Deed while cracking no longer leaves you with two; sudden death ends at once when the tied players leave; no zip line or grapple while glued; no grappling into a rival vault; a discarded half-used Grapple no longer shortens the next one.
- Background music loop (made by tools/audio/generate_music.py) with its own volume in Settings.
- The Big Job now ends if the thief abandons it: 15 s after breaking off a safe, or 45 s without starting the next one after a finished stage.
- Card pacing and money changed: a choice of 2 cards every 20 s (10 s in Vault Rush), hand of 5, only Cash Bundles turn into money, every building pays 0.5 / 1 / 1.5K every 20 s, coins fly to your vault.
