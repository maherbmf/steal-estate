# Setting up a Windows PC

Do this once on **each** of the two PCs. About 30 minutes each.

## 1. Install the tools

| # | Tool | Get it from | What to do |
|---|---|---|---|
| 1 | Git for Windows | https://git-scm.com/download/win | Run it, keep every default. |
| 2 | Git LFS | https://git-lfs.com | Run it, keep every default. |
| 3 | GitHub Desktop | https://desktop.github.com | Install and sign in. |
| 4 | Godot **4.8 stable**, Windows, standard (not ".NET") | https://godotengine.org/download/archive/4.8-stable/ | Unzip both files inside to `C:\Godot\`. Right-click `Godot_v4.8-stable_win64.exe`, Pin to taskbar. |
| 5 | Steam | https://store.steampowered.com/about/ | Each PC signs into its **own** account. The two accounts must be Steam friends. |
| 6 | OBS Studio | https://obsproject.com/download | Add one "Game Capture" source. Settings, Output, record as MP4. |

Optional: a gamepad (Xbox style). Python 3 (https://www.python.org/downloads/, tick "Add to PATH") and Blender are not needed for the prototype.

## 2. Get the game

1. Open GitHub Desktop.
2. File, Clone repository, URL tab.
3. Repository URL: `https://github.com/maherbmf/steal-estate`
4. Local path: `C:\Games\steal-estate`, then Clone.

Later, to get new work: press **Fetch origin**, then **Pull origin**.

## 3. Check the tools

1. In File Explorer open `C:\Games\steal-estate\tools\setup`.
2. Double-click `check_tools.bat`. (If Windows warns you, choose "More info", "Run anyway".)
3. It saves `setup_report.txt` in `C:\Games\steal-estate`. Paste its contents to Claude.

## 4. Open and play

1. Start Godot. In the project list press **Import**.
2. Choose `C:\Games\steal-estate\project.godot`, then **Import & Edit**.
3. Wait for the first import to finish.
4. Press **F5** (or the play triangle, top right). In the game's menu click **Movement test floor**, then click inside the window to take control of the mouse.
5. Stop with **F8**, or Esc then Quit.

## Where errors show up

- Bottom of the Godot window: the **Output** panel and the **Debugger** panel. Errors are red.
- To copy one: select the red text, right-click, Copy. Paste it to Claude.

## Two copies of the game on one PC (needed later, for multiplayer)

Debug menu, **Customize Run Instances...**, tick "Enable Multiple Instances", set 2, OK, then press F5.

## Making a Windows .exe (only if asked)

1. In Godot: **Editor**, **Manage Export Templates**, **Download and Install** (once).
2. **Project**, **Export...**, choose **Windows Desktop**, **Export Project...**
3. Save it into a new empty folder, then copy the whole folder to the other PC.
