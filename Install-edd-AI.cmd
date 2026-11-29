@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-edd-AI.ps1"
set "rc=%ERRORLEVEL%"
pause
exit /b %rc%
