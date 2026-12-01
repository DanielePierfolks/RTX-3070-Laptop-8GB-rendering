@echo off
setlocal
chcp 65001 >nul
title GTA VI - VIctory V15-B6 CLEAN (Safe Rollback Native 1080p)

set "PWSH=pwsh.exe"
where pwsh.exe >nul 2>&1
if errorlevel 1 (
    if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe" (
        set "PWSH=%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe"
    ) else (
        echo [ERROR] PowerShell 7 ^(pwsh.exe^) not found.
        pause
        exit /b 1
    )
)

echo ========================================================================
echo   GTA VI ^(VIctory V15-B6 CLEAN Rollback^) - Native 1080p ^(No-DLSS / No-FG^)
echo   Commit 88d769c17 ^(v15b6-rtx3070^) ^| Cache cache-v15b6
echo ========================================================================
"%PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Play-GTA6-V15.ps1" -Profile SafeB6 %*
if errorlevel 1 (
    echo.
    echo [ERROR] Launch failed with exit code %ERRORLEVEL%.
    pause
    exit /b %ERRORLEVEL%
)
endlocal
