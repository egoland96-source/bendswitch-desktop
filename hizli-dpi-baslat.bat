@echo off
setlocal enabledelayedexpansion
title BendSwitch - Hizli DPI Baslatici

:: ================================================================
:: BENDSWITCH - HIZLI DPI BASLATICI
:: k_main.exe bulunamazsa GitHub Release'den otomatik indirir.
:: WinDivert.dll / WinDivert64.sys yoksa onlari da indirir.
:: ================================================================

:: 1. Yonetici yetkisi kontrolu (WinDivert surucusu icin zorunlu)
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [BILGI] WinDivert filtresi icin Yonetici yetkisi gerekiyor.
    echo Yonetici onayi isteniyor...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process cmd -ArgumentList '/c \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

:: 2. Calisma dizinini belirle
cd /d "%~dp0"

:: Github release temel URL (latest)
set "GH_RELEASE=https://github.com/egoland96-source/bendswitch-desktop/releases/latest/download"

:: ----------------------------------------------------------------
:: 3. k_main.exe konumunu dinamik tespit et
:: ----------------------------------------------------------------
set "K_MAIN_PATH="
set "K_BACKEND_DIR="

if exist "%~dp0backend\k_main.exe" (
    set "K_MAIN_PATH=%~dp0backend\k_main.exe"
    set "K_BACKEND_DIR=%~dp0backend"
) else if exist "%~dp0go-backend\k_main.exe" (
    set "K_MAIN_PATH=%~dp0go-backend\k_main.exe"
    set "K_BACKEND_DIR=%~dp0go-backend"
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
) else (
    for /f "delims=" %%F in ('dir /s /b "%~dp0k_main.exe" 2^>nul') do (
        if not defined K_MAIN_PATH (
            set "K_MAIN_PATH=%%~fF"
            set "K_BACKEND_DIR=%%~dpF"
            if "!K_BACKEND_DIR:~-1!"=="\" set "K_BACKEND_DIR=!K_BACKEND_DIR:~0,-1!"
        )
    )
)

:: ----------------------------------------------------------------
:: 4. k_main.exe bulunamadiysa GitHub Release'den indir
:: ----------------------------------------------------------------
if not defined K_MAIN_PATH (
    echo.
    echo ========================================================
    echo  k_main.exe bulunamadi - GitHub'dan indiriliyor...
    echo ========================================================
    echo.

    :: backend/ klasoru olustur
    if not exist "%~dp0backend" mkdir "%~dp0backend"
    set "K_BACKEND_DIR=%~dp0backend"
    set "K_MAIN_PATH=%~dp0backend\k_main.exe"

    echo [1/3] k_main.exe indiriliyor...
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "try { $p = '%GH_RELEASE%/k_main.exe'; $o = '%K_MAIN_PATH%'; Invoke-WebRequest -Uri $p -OutFile $o -UseBasicParsing; Write-Host 'OK' } catch { Write-Host 'HATA:' $_.Exception.Message }"

    if not exist "%K_MAIN_PATH%" (
        echo [HATA] k_main.exe indirilemedi! Internet baglantinizi kontrol edin.
        echo.
        echo Manuel indirme:
        echo %GH_RELEASE%/k_main.exe
        echo.
        pause
        exit /b 1
    )
    echo [1/3] k_main.exe indirildi.
)

:: ----------------------------------------------------------------
:: 5. WinDivert kutuphanelerini kontrol et / indir
:: ----------------------------------------------------------------
set "NEED_DLL=0"
if not exist "%K_BACKEND_DIR%\WinDivert.dll" set "NEED_DLL=1"
if not exist "%K_BACKEND_DIR%\WinDivert64.sys" set "NEED_DLL=1"

if "%NEED_DLL%"=="1" (
    :: Once yerel go-backend klasorunden kopyalamaya calis
    if exist "%~dp0go-backend\WinDivert.dll" (
        copy /y "%~dp0go-backend\WinDivert.dll" "%K_BACKEND_DIR%\WinDivert.dll" >nul 2>&1
        copy /y "%~dp0go-backend\WinDivert64.sys" "%K_BACKEND_DIR%\WinDivert64.sys" >nul 2>&1
        set "NEED_DLL=0"
    )
)
if "%NEED_DLL%"=="1" (
    echo [2/3] WinDivert kutuphaneleri indiriliyor...
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "try { Invoke-WebRequest '%GH_RELEASE%/WinDivert.dll' -OutFile '%K_BACKEND_DIR%\WinDivert.dll' -UseBasicParsing } catch { Write-Host 'WinDivert.dll HATA' }"
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "try { Invoke-WebRequest '%GH_RELEASE%/WinDivert64.sys' -OutFile '%K_BACKEND_DIR%\WinDivert64.sys' -UseBasicParsing } catch { Write-Host 'WinDivert64.sys HATA' }"
    echo [2/3] WinDivert kutuphaneleri hazir.
) else (
    echo [2/3] WinDivert kutuphaneleri mevcut.
)

:: ----------------------------------------------------------------
:: 6. Baslat
:: ----------------------------------------------------------------
cls
echo ========================================================
echo            BENDSWITCH - HIZLI DPI BASLATICI
echo ========================================================
echo.
echo [3/3] DNS Onbellegi Temizleniyor...
ipconfig /flushdns >nul 2>&1
echo.
echo Calisma Dizini : %K_BACKEND_DIR%
echo DPI Motoru     : %K_MAIN_PATH%
echo.
echo --------------------------------------------------------
echo  DPI Bypass Korumasi AKTIF!
echo  (Discord, Roblox, YouTube ve engelli tum siteler acik)
echo.
echo  Durdurmak icin bu pencereyi kapatiniz.
echo --------------------------------------------------------
echo.

cd /d "%K_BACKEND_DIR%"
"%K_MAIN_PATH%" --method=1 --adblock=true --fake=true --global=true --mode=full --sni-split

pause
