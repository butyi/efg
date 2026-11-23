@echo off
setlocal

REM ---- Locale-independent date and time using PowerShell ----
for /f "tokens=1,2" %%A in ('powershell.exe -NoProfile -Command "Get-Date -Format 'yy_MM_dd yyMMdd_HHmmss'"') do (
    set "DAY_DIR=%%A"
    set "TIMESTAMP=%%B"
)

set "ARCHIVE_DIR=C:\Users\bencsikj\SZEMETES\%DAY_DIR%"
set "ARCHIVE_NAME=%ARCHIVE_DIR%\elg_%TIMESTAMP%.zip"

REM ---- Create destination directory if it does not exist ----
if not exist "%ARCHIVE_DIR%" mkdir "%ARCHIVE_DIR%"

REM ---- Create archive recursively, excluding existing ZIP files ----
7z.exe a -tzip "%ARCHIVE_NAME%" -r * -xr!*.zip

if errorlevel 1 (
    echo.
    echo ERROR: Archive creation failed.
    exit /b 1
)

echo.
echo Archive created:
echo %ARCHIVE_NAME%

endlocal