
# Email Scheduler Flutter Admin

A Flutter app (web/desktop/mobile) to manage **Jobs** and **SMTP Accounts** of the .NET backend (EmailSchedulerApi).

## Quick Start

1. Ensure you have Flutter 3.22+ installed.
2. Unzip this folder and run inside it:
   ```bash
   flutter create .     # generates platform folders
   flutter pub get
   # Configure API base URL in lib/core/config.dart (defaults to http://localhost:5258)
   flutter run -d chrome  # or windows/macos
   ```

## Features
- View, create, update, delete **Jobs** and **SMTP Accounts**
- Toggle job **Enabled** on/off
- **Schedule Builder** (once / interval / cron / daily / weekly / monthly)
- Clean, responsive **tables** (DataTable2)

## Backend expected
- EmailSchedulerApi (.NET 8) with endpoints:
  - GET/POST/PATCH/DELETE `/api/jobs`
  - PATCH `/api/jobs/{id}/enabled`
  - GET/POST/PATCH/DELETE `/api/smtp-accounts`
