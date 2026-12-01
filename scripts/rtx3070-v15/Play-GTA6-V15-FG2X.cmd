@echo off
setlocal
chcp 65001 >nul
title GTA VI - VIctory V15-B8 FINAL2 (DLSS Balanced + DLSS-G 2X Smooth Story)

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
echo   GTA VI ^(VIctory V15-B8 FINAL2^) - DLSS Balanced + FrameGen 2X ^(35-42+ FPS^)
echo   Commit a960a0e0b ^(v15b8-rtx3070^) ^| Room 88%% ^| Cache cache-v15b8-final
echo ========================================================================
"%PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Play-GTA6-V15.ps1" -Profile SmoothFG2X %*
if errorlevel 1 (
    echo.
    echo [ERROR] Launch failed with exit code %ERRORLEVEL%.
    pause
    exit /b %ERRORLEVEL%
)
endlocal
