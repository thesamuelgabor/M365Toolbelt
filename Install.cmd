@echo off
title M365 Toolbelt installer
rem Double-click to install M365 Toolbelt from this folder.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
echo.
pause
