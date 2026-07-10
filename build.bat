@echo off
title Build Installer
cd /d "%~dp0"

echo ============================================
echo   Legal Platform - Installer Build Script
echo ============================================
echo.

:: 0. Check Inno Setup
set "ISCC="
for %%p in (
    "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
    "%ProgramFiles%\Inno Setup 6\ISCC.exe"
) do (
    if exist %%p set "ISCC=%%~p"
)
if "%ISCC%"=="" (
    echo [Error] Inno Setup 6 not found, please install:
    echo   https://jrsoftware.org/isdl.php
    pause
    exit /b 1
)
echo [1/4] Inno Setup: %ISCC%

:: 1. Clean up directories not needed for packaging
echo [2/4] Cleaning temp files and cache...
if exist "backend\venv" (
    echo   - Remove backend\venv (will be auto-rebuilt on run)
    rmdir /s /q "backend\venv"
)
for /d /r "backend" %%d in (__pycache__) do (
    if exist "%%d" rmdir /s /q "%%d"
)
del /s /q "backend\*.pyc" >nul 2>&1
if exist "frontend\node_modules" (
    echo   - Remove frontend\node_modules (not needed in installer)
    rmdir /s /q "frontend\node_modules"
)

:: 2. Ensure frontend is built
if not exist "frontend\dist\index.html" (
    echo [Warning] frontend\dist\index.html not found!
    echo   Please run in frontend dir: npm install ^&^& npm run build
    echo   Then run this script again.
    pause
    exit /b 1
)
echo [3/4] Frontend build OK

:: 3. Compile installer
echo [4/4] Compiling installer...
"%ISCC%" "installer.iss"
if errorlevel 1 (
    echo.
    echo [Error] Compile failed, check errors above
    pause
    exit /b 1
)

echo.
echo ============================================
echo   Build success!
echo   Installer at: Output\LegalPlatform_Setup_1.0.0.exe
echo ============================================
echo.
pause
