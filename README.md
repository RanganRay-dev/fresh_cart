# Fresh Cart

Flutter application for fruit vendors, with a Dart Shelf backend that validates
Firebase ID tokens and proxies requests to ERPNext.

## Prerequisites

- Flutter SDK compatible with Dart `>=3.4.0 <4.0.0`
- Dart SDK for the backend
- A Firebase project with Authentication enabled
- An ERPNext site and API credentials
- Android Studio/Xcode only for the platform builds you plan to use

## Initial setup

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

## Backend setup

1. Copy the backend environment template:

   ```sh
   cp backend/.env.example backend/.env
   ```

2. Fill in:

   - `FIREBASE_PROJECT_ID`
   - `ERP_API_URL`
   - `ERP_API_KEY`
   - `ERP_API_SECRET`
   - `ALLOWED_ORIGINS` (comma-separated browser origins)
   - `MAX_REQUEST_BYTES` (optional, defaults to 5 MB)

3. Start the backend:

   ```sh
   cd backend
   set -a
   source .env
   set +a
   dart run bin/server.dart
   ```

The backend exposes:

- `GET /health`
- `POST /api/vendors`
- `POST /api/customers`
- `POST /api/orders`
- `POST /api/files`

Protected routes require `Authorization: Bearer <Firebase ID token>`.

The backend environment file is intentionally ignored by Git. Never commit
ERPNext credentials.

## Flutter setup

Enable Firebase Authentication in the Firebase console:

- Email/password provider
- Phone provider

The Flutter project already contains generated Firebase options. For a new
Firebase project, run `flutterfire configure` and update the generated options.
Phone authentication on Android also requires the app's SHA-256 certificate
fingerprint in the Firebase console.

Run Flutter with the backend URL:

```sh
flutter run --dart-define=BACKEND_BASE_URL=http://localhost:8080
```

Use your deployed backend URL for Android, iOS, and web builds. Never put ERPNext
API credentials in `--dart-define`, Flutter assets, or the Flutter source.

## Google Maps

The Android manifest and web app use a Google Maps API key. Restrict that key in
Google Cloud to:

- The Android application package and SHA-1 certificate fingerprint
- The web host domains that serve the app

Do not reuse an unrestricted key for production.

## Android release signing

Before producing a release APK/AAB:

1. Create a release keystore.
2. Copy `android/key.properties.example` to `android/key.properties`.
3. Fill in the keystore password, key password, key alias, and keystore path.
4. Keep `android/key.properties` and `*.keystore`/`*.jks` files out of Git.

The Android release build is configured to use this signing file instead of
debug keys.

## GitHub upload checklist

Before pushing:

- Confirm `.env`, `backend/.env`, `android/key.properties`, and keystores are
  ignored.
- Confirm no ERPNext API key or secret appears in tracked source.
- Confirm Firebase configuration belongs to the intended project.
- Confirm Google Maps keys are restricted.
- Run `flutter analyze` and `flutter test`.
- Run `cd backend && dart analyze && dart test`.
- Review the repository for generated build output and local SDK paths.

Firebase web/API configuration values are client identifiers, not server
secrets. ERPNext credentials must remain in backend environment variables.
