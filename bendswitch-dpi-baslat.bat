@echo off
setlocal
title BendSwitch DPI Kurulum ve Baslatici

:: Yonetici yetkisi kontrolu
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Yonetici yetkisi gerekiyor, onay isteniyor...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process cmd -ArgumentList '/c \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

set "PROJE=C:\Dev\knots-vpn-desktop-v3"
set "K_MAIN=%PROJE%\backend\k_main.exe"
set "REPO=https://github.com/egoland96-source/bendswitch-desktop"

:: 1. Proje yoksa clone et
if not exist "%PROJE%\.git" (
    echo =========================================
    echo  BendSwitch ilk kez kuruluyor...
    echo =========================================
    echo.
    if not exist "C:\Dev" mkdir "C:\Dev"
    echo Repo indiriliyor: %REPO%
    git clone "%REPO%" "%PROJE%"
    if errorlevel 1 (
        echo.
        echo [HATA] Git clone basarisiz! Git yuklu mu?
        echo https://git-scm.com/download/win adresinden indirin.
        pause
        exit /b 1
    )
    echo.
    echo Kurulum tamamlandi!
    echo.
)

:: 2. backend\ klasoru yoksa olustur ve k_main.exe'yi kopyala
if not exist "%PROJE%\backend" mkdir "%PROJE%\backend"

if not exist "%K_MAIN%" (
    if exist "%PROJE%\go-backend\k_main.exe" (
        copy /y "%PROJE%\go-backend\k_main.exe" "%K_MAIN%" >nul
    )
)

:: 3. WinDivert dosyalarini da kopyala (k_main.exe yaninda olmali)
if exist "%PROJE%\go-backend\WinDivert.dll" (
    copy /y "%PROJE%\go-backend\WinDivert.dll" "%PROJE%\backend\WinDivert.dll" >nul 2>&1
    copy /y "%PROJE%\go-backend\WinDivert64.sys" "%PROJE%\backend\WinDivert64.sys" >nul 2>&1
)

:: 4. k_main.exe'yi calistir (aynen senin basit bat'in gibi)
cd /d "%PROJE%\backend"
k_main.exe

pause
