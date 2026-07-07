# Activity Tracker

A Flutter walking/running activity tracker with live GPS route recording, an offline-first local database, and Firebase sync.

## Features

- **Email/password and Google sign-in** via Firebase Authentication
- **Live activity tracking** — GPS route drawn in real time on Google Maps, with pause/resume, live distance/duration/pace, and current weather
- **Offline-first storage** — every activity is written to a local SQLite database first and synced to Cloud Firestore in the background whenever a connection is available
- **Dashboard** — lifetime stats, current streak, weekly comparison, personal records, and unlockable achievements
- **Activity history** — list and detail views with the full route redrawn on the map
- **Post-activity summary** — route recap and any achievements just unlocked

## Tech stack

| Layer | Choice |
|---|---|
| Framework | Flutter |
| Auth | Firebase Authentication (Email/Password, Google Sign-In) |
| Remote data | Cloud Firestore |
| Local data | sqflite (SQLite) |
| Maps | google_maps_flutter |
| Location | geolocator |
| Weather | OpenWeatherMap Current Weather API |
| Connectivity | connectivity_plus |

## Architecture

Local SQLite is the source of truth for activities and their route points. `ActivityRepository` handles all local reads/writes; `SyncService` watches connectivity and pushes any unsynced activities to Firestore, so the app is fully usable offline and catches up automatically once back online.

```
lib/
  screens/    UI screens (one per app screen)
  widgets/    Shared reusable widgets
  models/     Data classes (Activity, RoutePoint)
  services/   Firebase, location, weather, sync, repository logic
  providers/  App-wide state (reserved for future use)
  db/         SQLite setup
  theme/      Centralized color/typography/theme definitions
  utils/      Formatting, geo math, achievement rules
```

## Getting started

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and the Android SDK.
2. Clone the repo and fetch packages:
   ```
   flutter pub get
   ```
3. Create a Firebase project (Authentication + Firestore enabled) and run:
   ```
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart` and `android/app/google-services.json`. Both are
   gitignored on purpose — they're tied to a specific Firebase project, so each clone of this
   repo should generate its own rather than reuse a committed one.
4. Copy the secret templates and fill in your own API keys:
   ```
   copy android\secrets.properties.example android\secrets.properties
   copy lib\config\secrets.example.dart lib\config\secrets.dart
   ```
   - `MAPS_API_KEY` — a Google Maps SDK for Android key from Google Cloud Console
   - `owmApiKey` — a free API key from [OpenWeatherMap](https://openweathermap.org/api)
5. Run the app:
   ```
   flutter run
   ```

## Firestore security rules

Each user can only read/write their own `users/{uid}` document and their own `activities` documents:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    match /activities/{activityId} {
      allow read: if request.auth != null && request.auth.uid == resource.data.uid;
      allow create: if request.auth != null && request.auth.uid == request.resource.data.uid;
      allow update, delete: if request.auth != null && request.auth.uid == resource.data.uid;
    }
  }
}
```

## License

MIT — see [LICENSE](LICENSE).
