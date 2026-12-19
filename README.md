# Encore – live experience journal & event planner

CI6330 Mobile Application Development – Coursework 2 (Area 4: Entertainment and Lifestyle)

Encore lets you **log** the concerts, films, plays, matches and festivals you go to (rating, mood, spend, who you went with), **plan** the ones coming up (wishlist / booked, budget, countdown) and see **insights** about your going-out habits. It works fully offline and syncs to a Node.js/Express REST API when a connection is available.

```
encore/
├── backend/   Node.js + Express REST API (JWT auth, CRUD, JSON-file persistence)
├── app/       Flutter app (MVVM + Provider, SQLite offline cache + sync queue)
└── .vscode/   Launch configs and tasks for VS Code
```

## Requirements

| Tool | Version |
|---|---|
| Flutter SDK | 3.29 or newer (built and tested with 3.50.3 / Dart 3.14) |
| Node.js | 18 or newer (tested with 22) |
| Android Studio / Android SDK | for the emulator and APK build |
| VS Code extensions | *Flutter* and *Dart* (VS Code will prompt you) |

## Run it in VS Code

1. **Open the folder** `encore` in VS Code (File → Open Folder).
2. **Start the API** – open a terminal (Ctrl+`):
   ```bash
   cd backend
   npm install
   npm run seed      # optional: creates jayapranawan@encore.lk / E026673 with sample data
   npm start         # API on http://localhost:3000/api
   ```
   The console prints the URLs to use from the emulator and from a real phone.
3. **Start the app** – second terminal:
   ```bash
   cd app
   flutter pub get
   flutter run       # with an Android emulator running or a phone connected
   ```
   Or press **F5** and pick *Encore app (Flutter)* (the *API + App* compound starts both).
4. **Log in** with `jayapranawan@encore.lk` / `E026673`, or create an account.

### Pointing the app at the API

* **Android emulator:** the default `http://10.0.2.2:3000/api` already works (10.0.2.2 is your PC as seen from the emulator).
* **Real phone:** put the phone and PC on the same Wi-Fi, then tap the plug icon on the login screen (or *Profile → API server*) and enter `http://<your PC's IP>:3000/api`. Allow Node through Windows Firewall if asked.

## Try the offline mode

1. In the app, go to **Profile → Simulate offline mode** (or switch on airplane mode / stop the API).
2. Add, edit or delete experiences and plans – they save instantly and show a cloud icon; a banner shows how many changes are waiting.
3. Switch offline mode off (or restart the API). The app syncs automatically and the banner disappears.

## Tests

```bash
cd backend && npm test                         # 10 API tests (node:test + supertest)
cd app && flutter test                         # 26 unit, repository-sync and widget tests
cd app && flutter test tool/e2e_api_test.dart  # end-to-end against the running API
cd app && flutter test tool/screenshots_test.dart  # renders screens to app/build/screenshots
```

## Build the release APK

```bash
cd app
flutter build apk --release
# -> app/build/app/outputs/flutter-apk/app-release.apk
```
The APK needs a reachable API. For a demo on a phone, set the API server URL in the app as described above.

## REST API

All routes are under `/api`. Everything except `/health` and `/auth/register|login` needs `Authorization: Bearer <token>`.

| Method | Route | Purpose |
|---|---|---|
| GET | /health | Liveness check |
| POST | /auth/register | Create account → `{ token, user }` |
| POST | /auth/login | Log in → `{ token, user }` |
| GET / PUT | /auth/me | Read / update the profile name |
| GET | /experiences?search=&category= | List (search + filter) |
| GET | /experiences/:id | One record |
| POST | /experiences | Create (client sends a UUID; retries are idempotent) |
| PUT | /experiences/:id | Update (409 + server copy if the server has a newer edit) |
| DELETE | /experiences/:id | Delete |
| GET/POST/PUT/DELETE | /plans… | Same as experiences, for planned events |

Errors always come back as `{ "error": { "status", "message", "details?" } }` with 400/401/404/409/422/500 status codes.
