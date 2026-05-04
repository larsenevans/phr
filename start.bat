@echo off
echo =========================================
echo   Startujem BlueprintPharm (Docker)
echo =========================================

cd /d "%~dp0"

docker compose up -d

echo.
echo Server bezi! Pripravujem prehliadac...

:: Pockame 3 sekundy bez interakcie (kompatibilne)
ping -n 4 127.0.0.1 >nul

start http://localhost:8080

echo.
echo =========================================
echo   HOTOVO - Lokalny e-shop bezi na:
echo   http://localhost:8080
echo   WP Admin: http://localhost:8080/wp-admin
echo   phpMyAdmin: http://localhost:8081
echo =========================================
