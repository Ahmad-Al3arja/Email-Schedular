@echo off
echo ========================================
echo  Building Flutter Frontend for Production
echo ========================================

cd Front-End-Code

echo Cleaning previous builds...
flutter clean

echo Getting packages...
flutter pub get

echo Building web application for production...
flutter build web --release --web-renderer html --base-href /

echo ========================================
echo Frontend built successfully!
echo Built files are in: Front-End-Code/build/web
echo ========================================

echo.
echo Next steps:
echo 1. Copy the contents of 'Front-End-Code/build/web' to your IIS website folder
echo 2. Update the API URL in config.dart to point to your production API
echo 3. Configure IIS to serve static files and handle SPA routing

pause