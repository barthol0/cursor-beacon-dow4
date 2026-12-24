@echo off
title CursorBeacon installer
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\install.ps1" -GamePath "%~1"
echo.
rem Close by itself after a success; wait after a problem so the message can be read.
if errorlevel 1 (pause) else (echo   Done. This window closes in a few seconds. & timeout /t 6 >nul)
