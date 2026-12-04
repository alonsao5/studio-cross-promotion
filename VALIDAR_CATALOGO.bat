@echo off
chcp 65001 >nul
title VALIDAR_CATALOGO
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\catalog_tools.ps1" -Action validate
echo.
pause
