@echo off
chcp 65001 >nul
title ABRIR_REPOSITORIO
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\catalog_tools.ps1" -Action open-repo
