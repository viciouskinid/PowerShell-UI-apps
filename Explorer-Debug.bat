@echo off
rem Runs with a visible console so any startup error can be read.
cd /d "%~dp0"
powershell -STA -NoProfile -ExecutionPolicy Bypass -File "%~dp0Explorer.ps1" -Child
echo.
pause
