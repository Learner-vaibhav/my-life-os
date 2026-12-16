@echo off
title MY LIFE OS - Auto Builder (Android APK + Windows EXE)
echo ========================================================
echo   MY LIFE OS - Complete Project Setup and APK Builder
echo ========================================================
echo.

where flutter >nul 2>nul
if %errorlevel% neq 0 (
    echo [ERROR] Flutter SDK is not installed or not in PATH.
    echo Install Flutter from https://docs.flutter.dev/get-started/install/windows
    pause
    exit /b 1
)

if not exist "android" (
    echo [1/5] Generating Android and Windows runner folders...
    call flutter create . --platforms=android,windows --project-name my_life_os
)

echo [2/5] Installing packages (flutter pub get)...
call flutter pub get
if %errorlevel% neq 0 exit /b %errorlevel%

echo [3/5] Generating SQLite database code (build_runner)...
call dart run build_runner build --delete-conflicting-outputs
if %errorlevel% neq 0 exit /b %errorlevel%

echo [4/5] Running automated tests (flutter test)...
call flutter test
if %errorlevel% neq 0 exit /b %errorlevel%

echo [5/5] Building Android APK...
call flutter build apk --release

echo.
echo ========================================================
echo   DONE! Your Android APK is ready at:
echo   build\app\outputs\flutter-apk\app-release.apk
echo ========================================================
pause
