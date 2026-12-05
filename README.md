# San3a

Flutter app (Android and iOS) that connects Qena University students with craftsmen. A user posts a request with specialty, area and photos. Craftsmen send price offers. The user compares the offers and picks one.

The app's display name in the UI is the Arabic word for "craft". The package and repo name is `san3a`.

> **Status: step 1, UI scaffold.** Everything runs on in-memory mock data. There is no backend yet. Firebase (auth, database, storage) is the next step. See [docs/decisions.md](docs/decisions.md) for what is decided and what is open.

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

```bash
flutter pub get
flutter run                  # choose an Android or iOS device
flutter run -d chrome        # quick look in a browser
```

Mock sign-in: pick a role on the first screen, enter an Egyptian mobile number, then any 6-digit code.

| Role | Phone | Result |
| --- | --- | --- |
| User | any valid number, for example `01012345678` | the fixed mock customer |
| Craftsman | `01000000001` | approved craftsman (plumbing, electrical) |
| Craftsman | `01000000004` | registration pending approval |
| Craftsman | `01000000005` | registration rejected, with a reason, can resubmit |
| Craftsman | any other number | new craftsman, starts the registration form |
| Admin | any valid number | admin area |

## Check

```bash
flutter analyze
flutter test
flutter build web            # compile check without an Android SDK
flutter build apk            # needs the Android SDK
```

Screenshots in `docs/screenshots/` are generated from the mock data:

```bash
flutter test tool/screenshots_test.dart
```

## Documentation

- [docs/architecture.md](docs/architecture.md): structure, routing, state, money rules, how Firebase plugs in
- [docs/features.md](docs/features.md): features by role and what is mock
- [docs/decisions.md](docs/decisions.md): each decision and why, assumptions, open questions

## Screenshots

| | | |
| --- | --- | --- |
| ![welcome](docs/screenshots/01-welcome.png) | ![requests](docs/screenshots/04-user-requests.png) | ![offers](docs/screenshots/05-user-offers.png) |
| ![craftsman](docs/screenshots/07-craftsman-incoming.png) | ![work](docs/screenshots/09-craftsman-work.png) | ![admin](docs/screenshots/10-admin-dashboard.png) |
| ![signup](docs/screenshots/13-craftsman-signup.png) | ![rejected](docs/screenshots/14-craftsman-rejected.png) | ![rating](docs/screenshots/15-rating.png) |
| ![expired](docs/screenshots/16-request-expired.png) | | |
