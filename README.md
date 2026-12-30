# Office Attendance

A 100% offline Flutter Android app for tracking daily office attendance, styled in a dark navy and teal theme with local SQLite storage and zero watermarks.

## Features

- **Home Tab**
  - Displays today's weekday and full date with a date picker for past and current dates.
  - 5 status buttons: **Present** (Green), **Leave** (Red), **Half-Day** (Yellow), **Work From Home** (Blue), and **Holiday / Sunday** (Grey).
  - Optional **Daily remarks** input and **Save note** button (enabled after marking a status), with a clean saved-note card.
- **Calendar Tab**
  - Monthly color-coded calendar grid where Sundays are automatically marked grey (can be overridden if needed).
  - Tap any past or current day to view, edit, or clear its status and remarks.
  - Color legend for all 5 statuses below the grid.
- **Reports Tab**
  - Month switcher with 4 summary cards: **Working Days** (up to today, excluding Sundays and holidays), **Days Present**, **Leaves Taken**, and **Half-Days**.
  - Displays **Work from home days** and **Not yet marked** counts.
  - **Download CSV** and **Download PDF** (single-page A4 report, no watermarks) saved to `Downloads/OfficeAttendance/` with instant sharing via Android Sharesheet.
- **Settings Tab**
  - **Daily Reminder** toggle and time picker (default `7:00 PM`) that schedules local notifications only for unmarked non-Sunday days, plus a test alert button.
  - **Backup to JSON** and **Restore from JSON** (Merge or Replace all) for safe device transfers.
  - Local SQLite storage overview and confirmation-protected **Clear all records** action.

## Privacy & Offline Design

- All attendance records and settings live locally in SQLite on the device.
- Release builds do **not** request the `INTERNET` permission.

## Build APK Locally

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

## Download APK via GitHub Actions

This repository includes [`.github/workflows/build_apk.yml`](.github/workflows/build_apk.yml), which automatically builds and uploads the release APK artifact (`OfficeAttendance-release-apk`) on pushes to `main`/`master` or via **Actions -> Build Android APK -> Run workflow**.
