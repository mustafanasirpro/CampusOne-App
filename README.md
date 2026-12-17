# CampusOne Flutter

CampusOne has a Flutter interface for device posts, notes and PDFs, discussions, bookmarks, RSVPs, search and the personal timetable. **Campus Workspace** runs the bundled campus screens inside Flutter, including Tutor, Learn, published schedules, discussions, claims, notes, events, marketplace, notifications, moderation and AURA. Campus accounts and shared content use the existing Spring Boot, PostgreSQL and R2 services.

## Projects

Open **Projects** on the home dashboard to browse 56 public projects across 50 subjects. Search by course, project title, or keywords. OOP and MAD each have four projects. **Download** opens the project's repository, where you can get its source. **Documentation** opens the project's README. The catalog is bundled with the Flutter app in `assets/projects.json`.

## Android and Microsoft Edge

Use Flutter 3.47.5 stable with Dart 3.13.4. Visual Studio is only required for a Windows desktop target. Android and Edge do not need it. For Android, install the Android SDK and use a supported JDK (Java 21 was used for the Cloud build environment). The existing Android application ID is `com.example.campusone_simple`.

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <android-device-id>
```

The downloadable Android demo APK supports Android 7.0+ and starts in offline mode. If your existing installation was signed with a different debug key, build from this source using your original signing setup to update it and retain its data.

To run the complete app in Microsoft Edge, build Flutter web and start the included server from the project root:

```sh
flutter build web
dart run tool/serve_campusone.dart
```

Open `http://127.0.0.1:3000/` in Edge. The server hosts the Flutter build and the same-origin CampusOne API connection. For an HTTPS deployment, start it behind your HTTPS reverse proxy and set `CAMPUSONE_PUBLIC_ORIGIN` to the exact public origin, `CAMPUSONE_BIND=0.0.0.0` if needed, and `PORT` if your host specifies a port. If you use a custom R2 download domain, provide its origin with the Android Dart define `CAMPUSONE_STORAGE_ORIGIN`. Both Android and Edge use the existing production CampusOne API by default. Set `CAMPUSONE_API_URL` on the web server or pass it as an Android Dart define to use an alternate campus API.

The bundled SQLite worker and WASM file in `web/` are required. Run `dart run sqflite_common_ffi_web:setup --force` after changing the SQLite browser dependencies.

Offline mode starts automatically when no Firebase config is supplied. Use **Try working demo** to start with sample records. Android uses SQLite and private files. Edge uses SQLite backed by browser storage. Clearing site data removes the local web records and attachments. Changing the browser origin, including the development port, selects different browser storage.

## Connect Firebase after creating the project

1. In Firebase Console, register **Android** with package `com.example.campusone_simple` and register a **Web app** for Edge. Both must be in the same Firebase project.
2. Enable **Authentication → Email/Password**. Add the Flutter web hostname under Authentication authorized domains as needed (including localhost for local development if required).
3. Create the default **Cloud Firestore** database. With Firebase CLI authenticated to your project, deploy the included owner-only timetable rules:

   ```sh
   firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
   ```

4. Copy `firebase-config.example.json` to `firebase.android.json` and `firebase.web.json`. Fill each from its platform's Firebase app configuration. Android uses **mobilesdk_app_id** for the app ID, **project_number** for the sender ID, and the corresponding client **current_key** for the API key. For web, copy **appId**, **messagingSenderId**, **apiKey**, **projectId** and **authDomain**. Use client configuration values only.
5. Launch with the corresponding platform configuration:

   ```sh
   flutter run -d <android-device-id> --dart-define-from-file=firebase.android.json
   flutter run -d edge --dart-define-from-file=firebase.web.json
   ```

   For a connected production web build use `flutter build web --dart-define-from-file=firebase.web.json`. For an Android APK use the Android config with `flutter build apk --dart-define-from-file=firebase.android.json`.

Firebase mode uses Firebase Auth for sign-up, login and email password resets. The Flutter personal timetable uses Cloud Firestore per Firebase user. Flutter posts and attachments stay in local SQLite and private storage, with a separate local database for the Firebase project. Previous offline records can still be accessed by running without Firebase configuration. Website login, PostgreSQL records and the website timetable retain their existing account and storage.

To verify the connection, sign up on one platform, log into the same Firebase account on the other, add a timetable entry, and refresh or reopen **Classes** on the other device. Sign in with a second Firebase account to verify the timetable is private.

## Campus Workspace

Open **Campus Workspace** from sign-in or the **Campus** tab. Tutor, Learn Lab and the public class schedule open without a campus account. Shared modules such as notifications, claims and AURA use the campus account and existing role permissions. Firebase accounts continue to serve the Flutter account and Firestore timetable.

Tutor uses the existing Groq personal API-key setup. Open Tutor and add your key in its settings before starting live lessons. The Tutor screen, whiteboard and lesson controls are bundled. Live AI replies and campus records need network connectivity. Learn Lab and the bundled public schedule can load locally.

The workspace bundle in `assets/campus` was built from CampusOne website commit `f41cad253d62dcf046ef2d6e0fa3ead703c925e2`. To rebuild it, check out that commit in the CampusOne website repo, apply `tool/campus_workspace.patch`, run `npm ci`, and build with `VITE_CAMPUSONE_EMBEDDED=true VITE_API_BASE_URL=/api/v1 npm run build -- --base=./`. Replace the contents of `assets/campus` with the resulting `dist` directory, then rebuild Flutter.
