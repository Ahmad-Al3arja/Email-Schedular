@echo off
echo ========================================
echo  Complete Deployment Script
echo  Email Scheduler Application
echo ========================================

echo Building Flutter Frontend...
call deploy-frontend.bat

echo.
echo Building .NET Backend...
call deploy-backend.bat

echo.
echo ========================================
echo  Deployment Complete!
echo ========================================

echo.
echo Your deployment files are ready:
echo - Frontend: Front-End-Code/build/web
echo - Backend: Back-End-Code/publish
echo.
echo Manual steps remaining:
echo 1. Install .NET 8 Hosting Bundle on your server
echo 2. Set up SQL Server database
echo 3. Configure IIS with two applications:
echo    - Frontend (static files)
echo    - Backend API (ASP.NET Core)
echo 4. Update configuration files with production URLs
echo 5. Set up SSL certificates

pause