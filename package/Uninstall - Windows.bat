@echo off
title CursorBeacon uninstaller
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\install.ps1" -Uninstall -GamePath "%~1"
echo.
pause
