@echo off
rem Double-click this on Windows to start the app in its own window.
rem A black window opens alongside it: that is the server. Closing the app window stops it.
rem The first start sets up Python (and offers to install it if needed).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run.ps1" --app %*
if errorlevel 1 (
  echo.
  echo Something went wrong; see the messages above.
  pause
)
