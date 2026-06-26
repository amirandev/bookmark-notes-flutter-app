# Bookmark Notes

A Flutter app for saving bookmarks, notes, screenshots, and setting reminders with push notifications.

## Features

### Collections
- Create collections to organize your bookmarks and notes
- Optional cover image for each collection
- Grid view with icons and bookmark counts
- Delete collection with all its contents

### Bookmarks
- **Link** — save URLs with auto-fetched metadata (title, OG image, favicon)
- **Text** — save text snippets with title and notes
- **Note** — notes-focused entry with larger input area
- **Screenshot** — pick an image from your gallery with optional title and notes
- Unified add form — all fields visible at once, type auto-detected
- Full-screen image viewer with pinch-to-zoom
- Open links in browser, copy links to clipboard
- Edit and delete bookmarks

### Notes & Links Tabs
- Flat lists of all notes (text type) and links across all collections
- Filter by month (chip selector)
- Filter by date range
- Sort ascending/descending by date
- Search by title, URL, or notes content
- Infinite scroll pagination (20 items per page)

### Reminders
- Create reminders with title, notes, and scheduled date/time
- Toggle on/off (disable without deleting)
- Repeat options: None, Daily, or Weekly (pick specific days)
- Push notifications with vibration and sound
- Background worker checks every ~15 minutes for due reminders
- Mark reminders as completed

### Storage
- Local SQLite database (sqflite)
- Images stored in app documents directory
- Automatic database migration

## Tech Stack

- **Flutter** with Material 3 design
- **sqflite** for local database
- **flutter_local_notifications** for push notifications
- **workmanager** for background reminder checks
- **image_picker** for gallery access
- **url_launcher** for opening links
- **http** for metadata fetching

## Getting Started

```bash
flutter pub get
flutter run
```

Requires Android device/emulator (SQLite + notifications not supported on web).
