# Uploading builds, day-one patch and hotfixes

Source (13 Dec 2026): https://partner.steamgames.com/doc/sdk/uploading. These steps have **not been tried** for this game. Practise on a test branch first.

A **depot** is Steam's box of game files. A **branch** is a channel players receive; "default" is what everyone gets.

## One-time setup (after the fee is paid)
1. Ask Claude to replace the test app ID 480 with yours (in `scripts/autoload/steam_service.gd` and `steam_appid.txt`).
2. In Steamworks, note your app ID and depot ID. Set the launch option to `StealEstate.exe` on Windows.
3. Make a separate Steam account for uploading with only "Edit App Metadata" and "Publish App Changes To Steam". Turn on Steam Guard with a phone.
4. Download the Steamworks SDK. **Keep it outside this project folder.**
5. Copy the two files in `steampipe/` into the SDK's `tools\ContentBuilder\scripts` folder. Replace `YOUR_APP_ID` and `YOUR_DEPOT_ID`, including in the depot file's name. Compare with the SDK's `simple_app_build.vdf`.

Never type your password into a file, a chat with Claude, or GitHub.

## Upload a build
1. In Godot: Project, Export, Windows Desktop, Export Project; **untick "Export With Debug"**.
2. Empty `tools\ContentBuilder\content`, then export into it. It should hold `StealEstate.exe` and its DLL files. Do not include `steam_appid.txt`.
3. Run that build once on your PC.
4. Open a terminal in `tools\ContentBuilder\builder` and run (type the password and code when asked):
   `.\steamcmd.exe +login YOUR_UPLOAD_ACCOUNT +run_app_build ..\scripts\app_build_YOUR_APP_ID.vdf +quit`
5. Open `partner.steamgames.com/apps/builds/YOUR_APP_ID`. Find the new BuildID.
6. Set it live on a test branch (create one called `beta`). In Steam: game Properties, Betas, choose `beta`. Test on both PCs.
7. On the builds page, set the same build live on **default**. This must be done by hand and may ask for phone confirmation.

## Roll back
On the builds page, choose the previous good BuildID and set it live on default. Then tell players. Do this first if a patch breaks the game; fix afterwards.

## Day-one patch plan
- Before release: keep the released BuildID written down.
- Release day: collect reports for the first hours. Patch only crashes, failure to start or join, and lost progress.
- All players in a match need the same version: announce patches and avoid releasing them at busy hours.

## Hotfix routine
1. Confirm the bug (version, steps, log).
2. If many players cannot play and the last build could: roll back now.
3. Give Claude the report and log. Claude makes one small fix.
4. Export, upload, set on `beta`.
5. Two PCs: start, host, join, play one match, and check the bug.
6. Set live on default. Note the BuildID.
7. Post patch notes. Watch for an hour.

No late-night releases when tired, and no new features in a hotfix.

For the demo or Playtest, repeat with that app's own app ID, depot ID and script copies.
