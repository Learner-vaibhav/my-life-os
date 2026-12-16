# MY LIFE OS — Complete Personal Productivity & Life Management System

Complete cross-platform Flutter application for **Android** and **Windows Desktop** featuring:
- **Offline-First SQLite Database (Drift)** + **Supabase Cloud Backup & Sync**
- **Main Dashboard** with live clock, active/next task, sleep health advisory, streaks, trading & study progress
- **Routine Management System**: Fixed Mode (`04:00–23:00` default schedule) & Flexible Mode (add/edit/delete/shift/reschedule), 6 Schedule Templates, editable Sleep Settings
- **Alarm & Notification Center**: Per-activity lead time, sound, vibration, snooze, repeat, Android exact-alarm status & Windows desktop notifications
- **Habit Tracker**: 10 default habits + custom habits, manual check-in, Daily/Weekly/Monthly views, streaks & historical calendar
- **Trading Lab**: Trading Dashboard, 100-Trade Backtest Challenge (`0–100`), Trade Recorder with R:R & screenshots, SMC Chart Analysis Checklist (with valid **No Trade** option), FL Chart Analytics
- **Study Manager**: Completely independent **Civil Engineering** & **Government Exam Preparation** workspaces with live Study Timer, syllabus hierarchy, revision tracking & mock tests
- **College & Project Manager**: Assignments, structural projects, skill tasks, deadlines, priorities & free-slot filter
- **Fitness, Sleep & Gaming/Leisure Balance**: Walking, exercise, overnight sleep, power nap & planned-vs-actual leisure limits
- **Daily Journal**: Structured daily reflection, mood/energy ratings, auto-pull tasks & searchable archive
- **Analytics & Backup**: Daily/Weekly/Monthly FL Charts + 1-Click JSON Backup Export & Restore

## How to Build the Android APK (2 Easy Options)

### Option A: Zero Local Setup via GitHub Actions (Recommended)
1. Create a free repository on GitHub (e.g. `my-life-os`).
2. Upload all files inside this folder to the repository.
3. Open the **Actions** tab on GitHub -> click **Build MY LIFE OS Android APK & Windows EXE** -> download **`MY_LIFE_OS_Android_APKs`** and install `app-arm64-v8a-release.apk` on your Android phone.

### Option B: Build Locally on Windows PC
1. Double-click **`build_apk_and_windows.bat`** (requires Flutter SDK installed).
2. Your APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.
