# Build an APK

For a machine that already runs the app from source with Flutter installed.

```bash
cd san3a
git pull
flutter pub get
flutter build apk --release
```

The file is `build/app/outputs/flutter-apk/app-release.apk` (about 20 to 40 MB).

## Install on a phone

- With a cable: enable Developer options and USB debugging, then `adb install -r build/app/outputs/flutter-apk/app-release.apk`.
- Without a cable: send the APK to the phone (Drive, Telegram, WhatsApp as a document, a USB stick), open it, and allow "Install unknown apps" for the app you opened it from.

## What this build is

The release build is signed with the Flutter debug key (the project has no release keystore). That is fine for a demo:

- It installs and runs on any Android phone, and works like the app from `flutter run` (same Firebase project, same email sign-in).
- It cannot be uploaded to Google Play. Play needs a build signed with your own upload key.
- Each machine has its own debug key. An APK built on another machine has a different signature, so install it over the old one only after uninstalling the old one.
- Phone sign-in is not used, so no SHA-1 or SHA-256 is needed in Firebase for email and password sign-in.

For a smaller file per phone type: `flutter build apk --release --split-per-abi` (pick `app-arm64-v8a-release.apk` for nearly every modern phone).

## Before the Play Store (later)

Create an upload keystore, add `android/key.properties`, point `android/app/build.gradle*` at it, and build an app bundle with `flutter build appbundle --release`.
