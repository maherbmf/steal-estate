@echo off
rem Prints the version of every tool, or MISSING, and saves it to setup_report.txt.
cd /d "%~dp0..\.."
where git >nul 2>&1 && git lfs install >nul 2>&1
call :report > setup_report.txt 2>&1
type setup_report.txt
echo.
echo Saved to %CD%\setup_report.txt - please paste it to Claude.
pause
exit /b

:report
echo Steal Estate tool check
echo Computer: %COMPUTERNAME%
ver
set "G=C:\Godot\Godot_v4.8-stable_win64_console.exe"
if not exist "%G%" set "G=%USERPROFILE%\godot\4.8\Godot_v4.8-stable_win64_console.exe"
if exist "%G%" (for /f "delims=" %%v in ('"%G%" --headless --version') do echo Godot: %%v) else (echo Godot: MISSING ^(expected in C:\Godot^))
where git >nul 2>&1 && (git --version) || echo Git: MISSING
git lfs version >nul 2>&1 && (git lfs version) || echo Git LFS: MISSING
if exist "%LOCALAPPDATA%\GitHubDesktop\GitHubDesktop.exe" (echo GitHub Desktop: installed) else (echo GitHub Desktop: MISSING)
reg query "HKCU\Software\Valve\Steam" /v SteamExe >nul 2>&1 && (echo Steam: installed) || echo Steam: MISSING
if exist "%ProgramFiles%\obs-studio\bin\64bit\obs64.exe" (echo OBS Studio: installed) else (echo OBS Studio: MISSING)
where python >nul 2>&1 && (python --version) || echo Python ^(optional^): not found
where blender >nul 2>&1 && (blender --version) || echo Blender ^(not needed until later^): not found
powershell -NoProfile -Command "'Graphics: ' + ((Get-CimInstance Win32_VideoController).Name -join ', ')"
exit /b
