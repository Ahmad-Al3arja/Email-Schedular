@echo off
echo ========================================
echo  Starting Email Scheduler for Network Testing
echo  Local Network IP: 192.168.1.16:5258
echo ========================================

echo.
echo Starting Backend API...
start /B cmd /c "cd Back-End-Code && dotnet run --urls=http://0.0.0.0:5258"

echo Waiting for backend to start...
timeout /t 5 /nobreak >nul

echo.
echo Starting Flutter Frontend...
start /B cmd /c "cd Front-End-Code && flutter run -d web-server --web-hostname 0.0.0.0 --web-port 3000"

echo.
echo ========================================
echo  Network Access URLs:
echo ========================================
echo.
echo Frontend (accessible from other devices):
echo   http://192.168.1.16:3000
echo.
echo Backend API (for testing):
echo   http://192.168.1.16:5258/swagger
echo.
echo From other devices on your network:
echo   - Open browser and go to: http://192.168.1.16:3000
echo   - Make sure Windows Firewall allows these ports
echo.
echo ========================================

echo.
echo Press any key to stop both services...
pause >nul

echo Stopping services...
taskkill /f /im dotnet.exe >nul 2>&1
taskkill /f /im flutter.exe >nul 2>&1
taskkill /f /im dart.exe >nul 2>&1

echo Services stopped. Press any key to exit.
pause >nul