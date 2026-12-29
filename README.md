# jinanam_property_member

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Mobile authentication

Sign-in uses the Haventria API at `https://api.jinanamproperty.com/api` by
default. To use another API environment, pass its base URL at build/run time:

```sh
flutter run --dart-define=API_BASE_URL=https://api.example.com/api
```

Authentication verifies the email and password, then requires the user to
select one of the returned Admin or Resident profiles. Security/Guard profiles
are intentionally hidden in this app.

## Opinion polls

Society admins can create and manage polls from **Community > Opinion Poll**.
Residents can vote and review their responses from **More > Activity > Opinion
Polls**. The Opinion Poll endpoints must be deployed on the configured API
host for these screens to load.

## Android release for Google Play

The Android application ID for this build is `com.jinanamproperty.all`; keep it
unchanged after creating its Play Console app. This is separate from the
previous `com.jinanamproperty.member` app, so do not upload this build to that
app's listing. Release builds use the Flutter SDK's current target SDK
(Android 16 / API 36) and must be signed with an upload key. Google Play App
Signing should be enabled when creating the new app in Play Console.

For this checkout, an upload keystore and matching `android/key.properties`
have been generated locally. Both are ignored by Git. Back up both securely
before building on another machine, and do not replace the key after registering
its certificate with Play Console.

For a fresh checkout with no registered upload key, create one with `keytool`.
It prompts for passwords; do not put them in the command line:

```sh
keytool -genkeypair -v \
  -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

Create `android/key.properties` (ignored by Git) with the keystore credentials:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

Build and verify a release Android App Bundle:

```sh
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
```

After `flutter clean`, run `flutter pub get` before using any build command with
`--no-pub`; otherwise Flutter's generated plugin metadata may be missing.

The signed bundle is written to
`build/app/outputs/bundle/release/app-release.aab`. Increment the build number
in `pubspec.yaml` for every subsequent Play release. Before submission, complete
the Play Console store listing, app-content and Data safety declarations, and
provide the required screenshots and feature graphic.
