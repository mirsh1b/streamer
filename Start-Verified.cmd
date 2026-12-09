@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0check-startup.ps1" -Launch %*
if errorlevel 1 (
  echo Startup validation failed. See test-output for logs.
  pause
  exit /b 1
)
