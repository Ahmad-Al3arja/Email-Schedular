# 🚀 Email Scheduler - IIS Deployment Guide

## Prerequisites

### Software Requirements
- **Windows Server** with IIS installed
- **.NET 8 Hosting Bundle** - [Download here](https://dotnet.microsoft.com/download/dotnet/8.0)
- **SQL Server** (Express, Standard, or Enterprise)
- **IIS Manager** with ASP.NET Core Module

### Hardware Requirements
- **RAM**: Minimum 4GB, Recommended 8GB+
- **Storage**: 10GB+ free space
- **CPU**: 2+ cores recommended

## Step 1: Prepare Your Server

### 1.1 Install .NET 8 Hosting Bundle
```bash
# Download and install from Microsoft
# Restart IIS after installation
iisreset
```

### 1.2 Enable IIS Features
```powershell
# Run in PowerShell as Administrator
Enable-WindowsOptionalFeature -Online -FeatureName IIS-WebServerRole
Enable-WindowsOptionalFeature -Online -FeatureName IIS-WebServer
Enable-WindowsOptionalFeature -Online -FeatureName IIS-CommonHttpFeatures
Enable-WindowsOptionalFeature -Online -FeatureName IIS-HttpErrors
Enable-WindowsOptionalFeature -Online -FeatureName IIS-HttpLogging
Enable-WindowsOptionalFeature -Online -FeatureName IIS-RequestFiltering
Enable-WindowsOptionalFeature -Online -FeatureName IIS-StaticContent
Enable-WindowsOptionalFeature -Online -FeatureName IIS-DefaultDocument
```

## Step 2: Build Applications

### 2.1 Build Both Applications
```bash
# Run from the project root directory
.\deploy-all.bat
```

### 2.2 Manual Build (Alternative)
```bash
# Frontend
cd Front-End-Code
flutter build web --release --web-renderer html --base-href /

# Backend
cd Back-End-Code
dotnet publish --configuration Release --output "./publish"
```

## Step 3: Database Setup

### 3.1 Create Database
```sql
-- Connect to SQL Server and run:
CREATE DATABASE EmailScheduler_Prod;
```

### 3.2 Update Connection String
Edit `Back-End-Code/publish/appsettings.Production.json`:
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=YOUR_SERVER;Database=EmailScheduler_Prod;Integrated Security=true;TrustServerCertificate=true;"
  }
}
```

## Step 4: Configure IIS

### 4.1 Create Application Pool
1. Open **IIS Manager**
2. Right-click **Application Pools** → **Add Application Pool**
3. Name: `EmailSchedulerPool`
4. .NET CLR Version: **No Managed Code**
5. Managed Pipeline Mode: **Integrated**
6. Advanced Settings:
   - Identity: **ApplicationPoolIdentity**
   - Enable 32-Bit Applications: **False**

### 4.2 Create Website for Frontend
1. Right-click **Sites** → **Add Website**
2. Settings:
   - **Site name**: `EmailScheduler-Frontend`
   - **Application pool**: `EmailSchedulerPool`
   - **Physical path**: `C:\inetpub\wwwroot\EmailScheduler`
   - **Port**: `80` (or your preferred port)

### 4.3 Create Application for Backend API
1. Right-click **EmailScheduler-Frontend** → **Add Application**
2. Settings:
   - **Alias**: `api`
   - **Application pool**: `EmailSchedulerPool`
   - **Physical path**: `C:\inetpub\wwwroot\EmailScheduler\api`

## Step 5: Deploy Files

### 5.1 Deploy Frontend
```bash
# Copy built Flutter files to IIS website
xcopy "Front-End-Code\build\web\*" "C:\inetpub\wwwroot\EmailScheduler\" /E /I /H /Y
```

### 5.2 Deploy Backend
```bash
# Copy published .NET files to IIS application
xcopy "Back-End-Code\publish\*" "C:\inetpub\wwwroot\EmailScheduler\api\" /E /I /H /Y
```

## Step 6: Update Configuration

### 6.1 Update Frontend API URL
Edit `Front-End-Code/lib/core/config.dart` before building:
```dart
static const String _productionUrl = 'https://yourdomain.com/api';
```

### 6.2 Update Backend CORS
Edit `appsettings.Production.json`:
```json
{
  "Jwt": {
    "Key": "your-super-secret-jwt-key-minimum-32-characters-long"
  }
}
```

Update `Program.cs` CORS origins:
```csharp
policy.WithOrigins("https://yourdomain.com", "https://www.yourdomain.com")
```

## Step 7: Set Permissions

### 7.1 Folder Permissions
```bash
# Grant IIS_IUSRS permissions to application folders
icacls "C:\inetpub\wwwroot\EmailScheduler" /grant "IIS_IUSRS:(OI)(CI)F" /T
icacls "C:\inetpub\wwwroot\EmailScheduler\api" /grant "IIS_IUSRS:(OI)(CI)F" /T
```

### 7.2 Create Logs Directory
```bash
mkdir "C:\inetpub\wwwroot\EmailScheduler\api\logs"
icacls "C:\inetpub\wwwroot\EmailScheduler\api\logs" /grant "IIS_IUSRS:(OI)(CI)F" /T
```

## Step 8: SSL Certificate (Recommended)

### 8.1 Install SSL Certificate
1. Obtain SSL certificate from provider
2. Install in **IIS Manager** → **Server Certificates**
3. Bind to your website:
   - Right-click site → **Edit Bindings**
   - Add HTTPS binding with certificate

### 8.2 Force HTTPS (Optional)
Add to `web.config`:
```xml
<rule name="Redirect to HTTPS" stopProcessing="true">
  <match url=".*" />
  <conditions>
    <add input="{HTTPS}" pattern="off" ignoreCase="true" />
  </conditions>
  <action type="Redirect" url="https://{HTTP_HOST}/{R:0}" redirectType="Permanent" />
</rule>
```

## Step 9: Test Deployment

### 9.1 Basic Tests
1. **Frontend**: Visit `https://yourdomain.com`
2. **Backend**: Visit `https://yourdomain.com/api/health`
3. **Login**: Test user authentication
4. **Features**: Test job creation, user management

### 9.2 Monitor Logs
```bash
# Check application logs
Get-Content "C:\inetpub\wwwroot\EmailScheduler\api\logs\*.txt" -Wait
```

## Step 10: Production Maintenance

### 10.1 Regular Tasks
- **Database backups**
- **Log file cleanup**
- **SSL certificate renewal**
- **Application updates**

### 10.2 Monitoring
- Set up **Application Insights** (optional)
- Configure **health checks**
- Monitor **performance counters**

## 🔧 Troubleshooting

### Common Issues

**502 Bad Gateway**
- Check .NET Hosting Bundle installed
- Verify Application Pool settings
- Check file permissions

**CORS Errors**
- Update CORS origins in backend
- Check network configuration

**Database Connection Issues**
- Verify connection string
- Check SQL Server service running
- Verify database permissions

**Flutter Loading Issues**
- Check web.config for SPA routing
- Verify static file serving
- Check console for JavaScript errors

## 📞 Support

For issues with this deployment:
1. Check logs in `api/logs/` directory
2. Verify all prerequisites installed
3. Ensure database connectivity
4. Test individual components

---

## 📋 Final Directory Structure

```
C:\inetpub\wwwroot\EmailScheduler\
├── index.html                 (Flutter frontend)
├── main.dart.js
├── assets/
├── web.config                 (Frontend routing)
└── api/                       (Backend application)
    ├── EmailSchedulerApi.dll
    ├── appsettings.Production.json
    ├── web.config             (Backend configuration)
    └── logs/                  (Application logs)
```

**🎉 Your Email Scheduler application is now deployed and ready for production use!**