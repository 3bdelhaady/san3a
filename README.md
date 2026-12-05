# San3a

Flutter app (Android and iOS) that connects Qena University students with craftsmen. A user posts a request with specialty, area and a text description. Craftsmen send price offers. The user compares the offers and picks one.

The app's display name in the UI is the Arabic word for "craft". The package and repo name is `san3a`.

> **Status: Firebase is wired for Android.** Email and password sign-in and Firestore are in the app (version 1 has no photos, so Storage is not used), with security rules in the repo. Turn on Email/Password and deploy the rules as described in [docs/firebase-setup.md](docs/firebase-setup.md). iOS needs its own Firebase app file later. See [docs/decisions.md](docs/decisions.md) for what is decided and what is open.

## Account types

| Account | What it does |
| --- | --- |
| User | Posts requests, compares offers, picks one, chats, confirms the job |
| Craftsman | Sees requests matching his specialties and areas, sends offers, tracks dues |
| Admin | Approves craftsmen, edits specialties and areas, sets the commission, reviews requests and complaints |

## Design

- Arabic only, right to left. The locale is fixed to `ar_EG`. All user-facing strings are Arabic and live in the code.
- Black and white only. No accent colour. Status is shown with text badges, not colour.
- Monochrome Material icons. Flat bordered cards, no shadows or gradients.
- Font: Cairo (SIL Open Font License, see `assets/fonts/OFL.txt`).

## Run

Requires Flutter (stable, Dart ^3.14). Tested with Flutter 3.50.2.

## Run it

```bash
git clone https://github.com/3bdelhaady/san3a.git
cd san3a
flutter pub get
flutter run                  # Android device or emulator
```

The repo contains `android/app/google-services.json`, so no other file is needed. The app uses the real Firebase project (email and password sign-in, and Firestore). Two things must be true on the Firebase side, see [docs/firebase-setup.md](docs/firebase-setup.md): the Email/Password provider is on, and the rules in `firestore.rules` are deployed. No SHA-1 and no billing account are needed.

First run, in this order:

1. In the Firebase console turn on Authentication > Sign-in method > Email/Password, and deploy `firestore.rules` (details in the setup doc).
2. `flutter run`, tap "no account? sign up", and register with an email, a password and your phone number (typed, not verified). "Forgot password" sends a reset email. The first launch on a new project fills the specialties, areas and a 0% commission by itself, for any role.
3. To open the admin area, sign up once, then in Firestore set `role` to `admin` on your `users` document and sign out and in. Without this you only see the customer and craftsman sides.

Build an APK: see [docs/build-apk.md](docs/build-apk.md).

Offline demo, no Firebase needed:

```bash
flutter run --dart-define=SAN3A_DEMO=true
```

### Offline demo

The demo build (`SAN3A_DEMO=true`) uses mock data, only asks for a demo phone and stores nothing. In the demo the account type is the button pressed on the first screen, and the phone picks the craftsman state. There is no admin button on the first screen: in the demo, sign in as admin only in tests (`AppState.signIn`).

| Role | Phone | Result |
| --- | --- | --- |
| User | any valid number, for example `01012345678` | the fixed mock customer |
| Craftsman | `01000000001` | approved craftsman (plumbing, electrical) |
| Craftsman | `01000000004` | registration pending approval |
| Craftsman | `01000000005` | registration rejected, with a reason, can resubmit |
| Craftsman | any other number | new craftsman, starts the registration form |
| Admin | not available in the demo | the admin role comes from the user record in Firebase |

## Check

```bash
flutter analyze
flutter test
flutter build web            # compile check without an Android SDK
flutter build apk            # needs the Android SDK
```

Screenshots in `docs/screenshots/` are generated from the demo data:

```bash
flutter test tool/screenshots_test.dart
```

## Documentation

- [docs/architecture.md](docs/architecture.md): structure, routing, state, money rules, how the Firebase layer works
- [docs/features.md](docs/features.md): features by role
- [docs/firebase-setup.md](docs/firebase-setup.md): console steps, deploying the rules, access model
- [docs/decisions.md](docs/decisions.md): each decision and why, assumptions, open questions

## Screenshots

| | | |
| --- | --- | --- |
| ![welcome](docs/screenshots/01-welcome.png) | ![requests](docs/screenshots/04-user-requests.png) | ![offers](docs/screenshots/05-user-offers.png) |
| ![craftsman](docs/screenshots/07-craftsman-incoming.png) | ![work](docs/screenshots/09-craftsman-work.png) | ![admin](docs/screenshots/10-admin-dashboard.png) |
| ![signup](docs/screenshots/13-craftsman-signup.png) | ![rejected](docs/screenshots/14-craftsman-rejected.png) | ![rating](docs/screenshots/15-rating.png) |
| ![expired](docs/screenshots/16-request-expired.png) | | |
