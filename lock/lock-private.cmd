@echo off
rem Locks the Private folder against agents. Windows only. Run it once, yourself. Add -Undo to reverse it.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0lock-private.ps1" %*
pause
