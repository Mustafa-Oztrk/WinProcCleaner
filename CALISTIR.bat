@echo off
chcp 65001 >nul
title Sistem Temizleyici - Baslatiliyor...

:: Yonetici yetkisi kontrol et, yoksa yukselt
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo  Yonetici yetkisi gerekiyor, UAC isteniyor...
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: PS1 dosyasinin ayni klasorde olup olmadigini kontrol et
if not exist "%~dp0sistem_temizleyici.ps1" (
    echo.
    echo  [HATA] sistem_temizleyici.ps1 bu klasorde bulunamadi!
    echo  CALISTIR.bat ve sistem_temizleyici.ps1 ayni klasorde olmali.
    echo.
    pause
    exit /b 1
)

:: Scripti calistir
cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -NoProfile -File "%~dp0sistem_temizleyici.ps1"
