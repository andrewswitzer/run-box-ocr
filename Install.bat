@echo off
if not exist "%~dp0install.ps1" (
  echo Nothing was changed. Right-click the zip file, choose Extract All, and run Install.bat from the new folder.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
pause
