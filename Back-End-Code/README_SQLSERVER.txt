SQL Server Express setup for EmailSchedulerApi
==============================================

1) Ensure SQL Server Express is installed and running.
   - Instance Name: SQLEXPRESS (default)
   - Enable TCP/IP in "SQL Server Configuration Manager" (SQL Server Network Configuration -> Protocols for SQLEXPRESS -> Enable).
   - Restart the SQL Server service.

2) Choose authentication:
   - Windows Auth (recommended for dev on the same machine)
   - or SQL Auth (enable mixed mode in SQL Server if needed)

3) Connection string (appsettings.json):
   Windows Auth (local machine):
     "Server=.\\SQLEXPRESS;Database=EmailScheduler;Trusted_Connection=True;Encrypt=True;TrustServerCertificate=True"

   SQL Auth:
     "Server=.\\SQLEXPRESS;Database=EmailScheduler;User Id=app_user;Password=YourStrong!Passw0rd;Encrypt=True;TrustServerCertificate=True"

4) Create database & login/user (only for SQL Auth) — run in SSMS or sqlcmd:

-- Create database (if not exists)
IF DB_ID('EmailScheduler') IS NULL
BEGIN
    CREATE DATABASE EmailScheduler;
END
GO

USE EmailScheduler;
GO

-- Create login at server level (if not exists)
IF NOT EXISTS (SELECT name FROM sys.server_principals WHERE name = 'app_user')
BEGIN
    CREATE LOGIN app_user WITH PASSWORD = 'YourStrong!Passw0rd', CHECK_POLICY = ON;
END
GO

-- Create user in the DB and grant permissions
IF NOT EXISTS (SELECT name FROM sys.database_principals WHERE name = 'app_user')
BEGIN
    CREATE USER app_user FOR LOGIN app_user;
END
GO

ALTER ROLE db_owner ADD MEMBER app_user;
GO

5) Switch the provider to SQL Server (already done in this variant):
   - EmailSchedulerApi.csproj uses Microsoft.EntityFrameworkCore.SqlServer
   - Program.cs uses opt.UseSqlServer(...)

6) (Re)create EF Core migrations and update the DB:
   dotnet restore
   dotnet tool install --global dotnet-ef
   dotnet ef migrations add InitSqlServer
   dotnet ef database update

   Note: If you created migrations for SQLite earlier, they aren't compatible across providers.
         Either delete previous migration files and create fresh ones, or use a "baseline" migration.

7) Run:
   dotnet run
   Swagger: http://localhost:5258/swagger

8) IIS notes:
   - Publish: dotnet publish -c Release
   - Set ENV ASPNETCORE_ENVIRONMENT=Production on the app pool/site.
   - Ensure the app pool identity has rights to the database if using Windows Auth.
   - Keep Encrypt=True;TrustServerCertificate=True for dev; use a real certificate in production.
