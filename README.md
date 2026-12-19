Encore - live experience journal and event planner

CI6330 Mobile Application Development - Coursework 2 (Area 4: Entertainment and Lifestyle)

Encore is an app for keeping track of the concerts, films, plays, matches and festivals I go to. You can log each one with a rating, mood, how much you spent and who you went with. You can also plan upcoming events (wishlist or booked, budget, countdown) and see some insights about your going-out habits. It works offline and syncs with a Node.js/Express REST API when there is a connection.

Folder structure:

encore/
  backend/   Node.js + Express REST API (JWT auth, CRUD, data saved in a JSON file)
  app/       Flutter app (MVVM + Provider, SQLite offline cache and sync queue)
  .vscode/   launch configs and tasks for VS Code


Requirements

- Flutter SDK 3.29 or newer (I built and tested it with 3.50.3 / Dart 3.14)
- Node.js 18 or newer (tested with 22)
- Android Studio / Android SDK for the emulator and building the APK
- Flutter and Dart extensions in VS Code (it will ask you to install them)


How to run it in VS Code

1. Open the encore folder in VS Code (File > Open Folder).

2. Start the API. Open a terminal (Ctrl+`) and run:

   cd backend
   npm install
   npm run seed
   npm start

   npm run seed is optional, it creates a test account (jayapranawan@encore.lk / E026673) with some sample data.
   The API runs on http://localhost:3000/api and the console shows the URLs to use from the emulator and from a real phone.

3. Start the app in a second terminal:

   cd app
   flutter pub get
   flutter run

   You need an Android emulator running or a phone connected. You can also press F5 and pick "Encore app (Flutter)". The "API + App" option starts both together.

4. Log in with jayapranawan@encore.lk / E026673 or create a new account.


Connecting the app to the API

Android emulator: the default http://10.0.2.2:3000/api already works (10.0.2.2 is your PC from the emulator's point of view).

Real phone: connect the phone and PC to the same Wi-Fi, then tap the plug icon on the login screen (or go to Profile > API server) and enter http://<your PC's IP>:3000/api. If Windows Firewall asks, allow Node through.


Testing offline mode

1. In the app go to Profile > Simulate offline mode (or turn on airplane mode, or just stop the API).
2. Add, edit or delete some experiences and plans. They save straight away and show a cloud icon, and a banner shows how many changes are waiting to sync.
3. Turn offline mode off (or start the API again). The app syncs by itself and the banner goes away.


Tests

cd backend && npm test
   10 API tests (node:test + supertest)

cd app && flutter test
   26 unit, repository sync and widget tests

cd app && flutter test tool/e2e_api_test.dart
   end to end tests against the running API

cd app && flutter test tool/screenshots_test.dart
   renders the screens to app/build/screenshots


Building the release APK

cd app
flutter build apk --release

The APK ends up in app/build/app/outputs/flutter-apk/app-release.apk
It needs to be able to reach the API, so if you're demoing on a phone set the API server URL in the app like explained above.


REST API

All routes start with /api. Everything except /health and /auth/register and /auth/login needs an Authorization: Bearer <token> header.

GET     /health                          check if the server is up
POST    /auth/register                   create an account, returns { token, user }
POST    /auth/login                      log in, returns { token, user }
GET/PUT /auth/me                         get or update the profile name
GET     /experiences?search=&category=   list experiences (with search and filter)
GET     /experiences/:id                 get one experience
POST    /experiences                     create (the client sends a UUID so retries don't create duplicates)
PUT     /experiences/:id                 update (returns 409 with the server copy if the server has a newer edit)
DELETE  /experiences/:id                 delete
/plans                                   same routes as experiences but for planned events

Errors always come back like { "error": { "status", "message", "details?" } } with status codes 400, 401, 404, 409, 422 or 500.
