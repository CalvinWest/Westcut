@echo off
rem Double-click to install or update Westcut from GitHub (asks for admin rights).
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0update-westcut.ps1" %*
