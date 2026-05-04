@echo off
echo =========================================
echo   Zastavujem BlueprintPharm (Docker)
echo =========================================

cd /d "%~dp0"

docker compose down

echo.
echo =========================================
echo   Vsetky kontajnery su zastavene.
echo =========================================
