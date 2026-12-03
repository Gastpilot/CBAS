@echo off
rem CBAS BG-Alarm starten (Fenster offen lassen)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0BG-Alarm.ps1" %*
pause
