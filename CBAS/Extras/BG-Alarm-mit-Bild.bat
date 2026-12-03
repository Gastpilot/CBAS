@echo off
rem CBAS BG-Alarm mit Screenshot im Push starten
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0BG-Alarm.ps1" -MitBild
pause
