@echo off
rem Makes darktable look and work like Lightroom. See README.md.
if not exist "%~dp0scripts\setup.ps1" (
  echo Please extract the ZIP file first: right-click it and choose Extract All.
  echo Then start %~nx0 in the extracted folder.
  if not defined DTL_NO_PAUSE pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup.ps1" %*
set result=%errorlevel%
if not defined DTL_NO_PAUSE pause
exit /b %result%
