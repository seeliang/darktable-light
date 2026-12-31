@echo off
rem Puts darktable's settings back as they were before install.cmd. See README.md.
if not exist "%~dp0scripts\setup.ps1" (
  echo Please extract the ZIP file first: right-click it and choose Extract All.
  echo Then start %~nx0 in the extracted folder.
  if not defined DTL_NO_PAUSE pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup.ps1" -Undo %*
set result=%errorlevel%
if not defined DTL_NO_PAUSE pause
exit /b %result%
