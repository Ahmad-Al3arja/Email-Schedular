# EmailSchedulerApi (.NET 8)

A full .NET 8 Web API port of your FastAPI + APScheduler + SQLite + SMTP app. It supports:

- CRUD for Jobs and SMTP accounts
- JSON fields (`ToAddrs`, `CcAddrs`, `Schedule`)
- Scheduling with Quartz.NET (once, interval, cron, daily, weekly, monthly)
- Email sending with optional TLS and credentials
- Auto-(re)scheduling on startup and on changes
- Swagger UI

## Endpoints
- `GET /api/jobs`
- `POST /api/jobs`
- `PATCH /api/jobs/{id}`
- `DELETE /api/jobs/{id}`
- `PATCH /api/jobs/{id}/enabled`

- `GET /api/smtp-accounts`
- `POST /api/smtp-accounts`
- `PATCH /api/smtp-accounts/{id}`
- `DELETE /api/smtp-accounts/{id}`

## Quick Start
1. Install **.NET 8 SDK**.
2. From the project folder:
   ```bash
   dotnet restore
   dotnet tool install --global dotnet-ef
   dotnet ef migrations add Init
   dotnet ef database update
   dotnet run
   ```
3. Open Swagger at `http://localhost:5258/swagger`

## Configuration
- Default DB is **SQLite** (`jobs.db`) via `appsettings.json`.
- To use **SQL Server** (IIS-friendly), change the connection string and `Program.cs`:
  ```csharp
  // Program.cs
  builder.Services.AddDbContext<AppDbContext>(opt =>
      opt.UseSqlServer(builder.Configuration.GetConnectionString("Default")));
  ```
  ```json
  // appsettings.json
  {
    "ConnectionStrings": {
      "Default": "Server=.;Database=jobs;Trusted_Connection=True;TrustServerCertificate=True"
    }
  }
  ```

## Schedule JSON examples
- **Once**
  ```json
  { "type": "once", "run_at": "2025-08-30T09:00:00Z" }
  ```
- **Interval (every 5 minutes)**
  ```json
  { "type": "interval", "minutes": 5, "start_at": "2025-08-30T07:00:00Z" }
  ```
- **Cron (every 5 min)** — both are accepted:
  ```json
  { "type": "cron", "cron": "*/5 * * * *" }
  // or with fields
  { "type": "cron", "minute": "*/5", "hour": "*", "day_of_week": "*", "day": "*", "month": "*" }
  ```
- **Daily at 09:30**
  ```json
  { "type": "daily", "at": "09:30" }
  ```
- **Weekly Monday 10:00**
  ```json
  { "type": "weekly", "dow": "MON", "at": "10:00" }
  ```
- **Monthly day 1 at 08:00**
  ```json
  { "type": "monthly", "day": 1, "at": "08:00" }
  ```

## Notes
- Accepts IANA time zone IDs like `Asia/Riyadh` using TimeZoneConverter.
- If you provide a 5-field cron (`*/5 * * * *`), we auto-prepend seconds for Quartz.
- Passwords are stored but **never** returned by the API.
