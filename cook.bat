@echo off
rem Custom Sky - double-click to create the material in UE 5.8 and cook it into .\assets\
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0cook.ps1" %*
echo.
pause
