@echo off
setlocal enabledelayedexpansion
title BendSwitch - Hizli DPI Baslatici

:: 1. Yonetici yetkisi kontrolu (WinDivert surucusu icin zorunlu)
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [BILGI] WinDivert filtresi icin Yonetici yetkisi gerekiyor.
    echo Yonetici onayi isteniyor...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process cmd -ArgumentList '/c \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

:: 2. Calisma dizini ve k_main.exe konumunu dinamik tespit et
cd /d "%~dp0"
set "K_MAIN_PATH="
set "K_BACKEND_DIR="

:: Olası k_main.exe konumlarını sırayla kontrol et
if exist "%~dp0backend\k_main.exe" (
    set "K_MAIN_PATH=%~dp0backend\k_main.exe"
    set "K_BACKEND_DIR=%~dp0backend"
) else if exist "%~dp0resources\backend\k_main.exe" (
    set "K_MAIN_PATH=%~dp0resources\backend\k_main.exe"
    set "K_BACKEND_DIR=%~dp0resources\backend"
) else if exist "%~dp0k_main.exe" (
    set "K_MAIN_PATH=%~dp0k_main.exe"
    set "K_BACKEND_DIR=%~dp0"
) else if exist "%~dp0go-backend\k_main.exe" (
    set "K_MAIN_PATH=%~dp0go-backend\k_main.exe"
    set "K_BACKEND_DIR=%~dp0go-backend"
) else if exist "%~dp0..\backend\k_main.exe" (
    set "K_MAIN_PATH=%~dp0..\backend\k_main.exe"
    set "K_BACKEND_DIR=%~dp0..\backend"
) else if exist "%~dp0..\resources\backend\k_main.exe" (
    set "K_MAIN_PATH=%~dp0..\resources\backend\k_main.exe"
    set "K_BACKEND_DIR=%~dp0..\resources\backend"
) else if exist "%LOCALAPPDATA%\Programs\bendswitch-desktop\resources\backend\k_main.exe" (
    set "K_MAIN_PATH=%LOCALAPPDATA%\Programs\bendswitch-desktop\resources\backend\k_main.exe"
    set "K_BACKEND_DIR=%LOCALAPPDATA%\Programs\bendswitch-desktop\resources\backend"
) else if exist "%LOCALAPPDATA%\Programs\BendSwitch\resources\backend\k_main.exe" (
    set "K_MAIN_PATH=%LOCALAPPDATA%\Programs\BendSwitch\resources\backend\k_main.exe"
    set "K_BACKEND_DIR=%LOCALAPPDATA%\Programs\BendSwitch\resources\backend"
) else if exist "%PROGRAMFILES%\BendSwitch\resources\backend\k_main.exe" (
    set "K_MAIN_PATH=%PROGRAMFILES%\BendSwitch\resources\backend\k_main.exe"
    set "K_BACKEND_DIR=%PROGRAMFILES%\BendSwitch\resources\backend"
) else if exist "C:\Dev\knots-vpn-desktop-v3\backend\k_main.exe" (
    set "K_MAIN_PATH=C:\Dev\knots-vpn-desktop-v3\backend\k_main.exe"
    set "K_BACKEND_DIR=C:\Dev\knots-vpn-desktop-v3\backend"
)

:: Klasor icinde derin arama fallback
if not defined K_MAIN_PATH (
    for /f "delims=" %%F in ('dir /s /b "%~dp0k_main.exe" 2^>nul') do (
        if not defined K_MAIN_PATH (
            set "K_MAIN_PATH=%%~fF"
            set "K_BACKEND_DIR=%%~dpF"
            :: trailing slash kaldir
            if "!K_BACKEND_DIR:~-1!"=="\" set "K_BACKEND_DIR=!K_BACKEND_DIR:~0,-1!"
        )
    )
)

if not defined K_MAIN_PATH (
    echo.
    echo ========================================================
    echo  [HATA] k_main.exe bulunamadi!
    echo ========================================================
    echo  DPI calistiricisi projenin klasorlerinde veya yuklu
    echo  BendSwitch kurulumunda tespit edilemedi.
    echo.
    echo  Lutfen "backend\k_main.exe" dosyasinin mevcut oldugundan
    echo  emin olun veya BendSwitch Setup ile kurulum yapin.
    echo ========================================================
    echo.
    pause
    exit /b 1
)

:: 3. WinDivert kutuphanelerini kontrol et (k_main.exe yaninda olmali)
if not exist "%K_BACKEND_DIR%\WinDivert.dll" (
    if exist "%~dp0go-backend\WinDivert.dll" (
        copy /y "%~dp0go-backend\WinDivert.dll" "%K_BACKEND_DIR%\WinDivert.dll" >nul 2>&1
    )
)
if not exist "%K_BACKEND_DIR%\WinDivert64.sys" (
    if exist "%~dp0go-backend\WinDivert64.sys" (
        copy /y "%~dp0go-backend\WinDivert64.sys" "%K_BACKEND_DIR%\WinDivert64.sys" >nul 2>&1
    )
)

cls
echo ========================================================
echo               BENDSWITCH - HIZLI DPI BASLATICI
echo ========================================================
echo.
echo [1/4] Calisma Dizini : %K_BACKEND_DIR%
echo [2/4] DPI Motoru     : %K_MAIN_PATH%
echo [3/4] DNS Onbellegi Temizleniyor...
ipconfig /flushdns >nul 2>&1
echo [4/4] WinDivert Filtresi ve SNI Split Aktif Ediliyor...
echo.
echo --------------------------------------------------------
echo  DPI Bypass Korumasi AKTIF!
echo  (Discord, Roblox, YouTube ve engelli tum siteler acik)
echo.
echo  Durdurmak icin bu konsol penceresini kapatiniz.
echo --------------------------------------------------------
echo.

:: 4. WinDivert dll/sys'in calisabilmesi icin backend klasorune gec
cd /d "%K_BACKEND_DIR%"

:: 5. Go DPI motorunu tam koruma bayraklariyla baslat
"%K_MAIN_PATH%" --method=1 --adblock=true --fake=true --global=true --mode=full --sni-split

pause
