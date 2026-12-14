# Known issues

## Not tested by people
- **Nobody has played a full match of the v3 rules except computer test players.** Fun, fairness and difficulty are unproven.
- Feel, gamepad, how the sounds sound, and voice chat with a real person are untested.
- Only tried on one PC (GTX 1080, 1080p). Weaker PCs are unknown; Settings has Medium and Low quality.

## Steam
- Never tried against real Steam. Two PCs with two friend accounts must check: start-up, hosting, inviting, joining, a whole match.
- Still uses the public test app number 480. Invites with the game closed cannot be tested until the game has its own number.
- The overlay may be missing when run from the Godot editor; use the exported build.

## Game
- Two and three players: whoever leads after day 2 wins more often than with four to six (see docs/balance/latest.md).
- Fonts come from Windows. On Linux or Steam Deck the text would look different.
- Music and sounds are made by our own scripts and were checked only by measuring. Nobody has listened to them critically yet; real recorded instruments would still sound richer.
- A changed copy of the game could cheat a little (timing, walking speed within limits). There is no ranked play.

## Repository
- `maherbmf/steal-estate` is public; the plan said private. The humans decide.
- `tools/setup/cloud_setup.sh` has only been run on Windows.
