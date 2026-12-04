@echo off
chcp 65001 >nul
title PUBLICAR_CAMBIOS
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\catalog_tools.ps1" -Action publish
echo.
pause
