@echo off
chcp 65001 >nul
title ABRIR_CATALOGO_ONLINE
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\catalog_tools.ps1" -Action open-online
