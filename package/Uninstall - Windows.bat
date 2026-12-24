@echo off
title CursorBeacon uninstaller
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\install.ps1" -Uninstall -GamePath "%~1"
echo.
if errorlevel 1 (pause) else (echo   Done. This window closes in a few seconds. & timeout /t 6 >nul)
