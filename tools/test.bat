@echo off
rem Runs all tests. Double-click, or run from the project folder.
cd /d "%~dp0.."
set "GODOT=C:\Godot\Godot_v4.8-stable_win64_console.exe"
if not exist "%GODOT%" set "GODOT=%USERPROFILE%\godot\4.8\Godot_v4.8-stable_win64_console.exe"
if not exist "%GODOT%" (echo Godot 4.8 not found. See docs\SETUP_WINDOWS.md & pause & exit /b 1)
"%GODOT%" --headless --path . --editor --quit
"%GODOT%" --headless --fixed-fps 60 --path . --script res://tests/run_all.gd
pause
