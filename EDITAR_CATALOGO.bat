@echo off
chcp 65001 >nul
title EDITAR_CATALOGO
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\catalog_tools.ps1" -Action edit
