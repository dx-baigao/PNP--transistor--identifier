@echo off
setlocal
rem Rebuild main.hex and main.lst from main.asm using Proteus's bundled ASEM-51.
set "ASEM_DIR=C:\Program Files\Labcenter Electronics\Proteus 9 Professional\Tools\ASEM51"
cd /d "%~dp0"
"%ASEM_DIR%\ASEM.EXE" main.asm main.hex main.lst "/INCLUDES:%ASEM_DIR%"
if errorlevel 1 (
  echo.
  echo Build FAILED. Fix main.asm, then run build.bat again.
  pause
  exit /b 1
)
echo.
echo Build OK: main.hex updated. Stop and Run again in Proteus.
pause
endlocal
