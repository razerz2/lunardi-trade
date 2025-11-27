@echo off
title Instalador Lunardi-Trade

echo ================================
echo     LUNARDI TRADE INSTALLER
echo ================================
echo.

echo Executando instalador PowerShell...
echo (Aguarde, isso pode levar alguns minutos.)
echo.

powershell -ExecutionPolicy Bypass -File "install-lunardi-trade.ps1"

echo.
echo ======================================
echo   INSTALACAO CONCLUIDA!
echo   Veja o log completo em:
echo   C:\lunardi-trade\install_log.txt
echo ======================================
pause
