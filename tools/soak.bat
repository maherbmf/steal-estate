@echo off
rem Network soak test (task 1.7). Run this on both PCs, play one match of about 10 minutes
rem over Steam, then quit the game. The connection log is copied to your Desktop.
cd /d "%~dp0.."
if exist StealEstate.exe (
  StealEstate.exe
) else (
  set "GODOT=C:\Godot\Godot_v4.8-stable_win64.exe"
  if not exist "C:\Godot\Godot_v4.8-stable_win64.exe" set "GODOT=%USERPROFILE%\godot\4.8\Godot_v4.8-stable_win64.exe"
  if not exist "C:\Godot\Godot_v4.8-stable_win64.exe" if not exist "%USERPROFILE%\godot\4.8\Godot_v4.8-stable_win64.exe" (
    echo Godot was not found. Run the game yourself; the log is in %APPDATA%\Godot\app_userdata\Steal Estate\logs
    pause
    exit /b 1
  )
  "%GODOT%" --path .
)
copy /y "%APPDATA%\Godot\app_userdata\Steal Estate\logs\game.log" "%USERPROFILE%\Desktop\steal-estate-soak.log" >nul
if errorlevel 1 (echo No log found.) else (echo Saved steal-estate-soak.log on your Desktop.)
pause
