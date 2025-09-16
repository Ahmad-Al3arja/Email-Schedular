@echo off
echo ========================================
echo  Building .NET Backend for Production
echo ========================================

cd Back-End-Code

echo Cleaning previous builds...
dotnet clean --configuration Release

echo Restoring packages...
dotnet restore

echo Building application...
dotnet build --configuration Release --no-restore

echo Publishing application...
dotnet publish --configuration Release --output "./publish" --no-build

echo ========================================
echo Backend built successfully!
echo Published to: Back-End-Code/publish
echo ========================================

echo.
echo Next steps:
echo 1. Copy the contents of 'Back-End-Code/publish' to your IIS application folder
echo 2. Configure IIS application pool for .NET 8
echo 3. Update connection string in appsettings.Production.json
echo 4. Update CORS origins in appsettings.Production.json

pause