@echo off
setlocal
chcp 65001 >nul
title GTA VI - VIctory V15-B8 FINAL2 (Safe Rollback Native 1080p)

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
echo   GTA VI ^(VIctory V15-B8 FINAL2 Rollback^) - Native 1080p ^(No-DLSS / No-FG^)
echo   Tag v15b8-final2-zh-rtx3070 ^| Cache cache-v15b8-final
echo ========================================================================
"%PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Play-GTA6-V16.ps1" -Profile SafeV15B8 %*
if errorlevel 1 (
    echo.
    echo [ERROR] Launch failed with exit code %ERRORLEVEL%.
    pause
    exit /b %ERRORLEVEL%
)
endlocal
