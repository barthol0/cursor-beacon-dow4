@echo off
title CursorBeacon installer
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\install.ps1" -GamePath "%~1"
echo.
pause
