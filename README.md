# صنعة (San3a)

تطبيق Flutter يربط طلاب جامعة قنا بصنايعية موثوقين. العميل ينشر طلب بالتخصص والمنطقة والصور، والصنايعية يبعتوا عروض أسعار، والعميل يقارن ويختار.

San3a is a Flutter app (Android and iOS) that connects Qena University students with craftsmen. A user posts a request, craftsmen send price offers, the user compares them and picks one.

> **Status: step 1, UI scaffold.** Everything runs on in-memory mock data. There is no backend yet. Firebase (auth, database, storage) comes in the next step. See [docs/decisions.md](docs/decisions.md) for what is decided and what is still open.

## Accounts

| Account | Arabic | What it does |
| --- | --- | --- |
| User | عميل | Posts requests, compares offers, picks one, chats, confirms the job |
| Craftsman | صنايعي | Sees requests that match his specialty and area, sends offers, tracks dues |
| Admin | مشرف | Approves craftsmen, edits specialties and areas, sets the commission, reviews requests and complaints |

## Design

- Arabic only, right to left. The locale is fixed to `ar_EG`.
- Black and white only. No accent colour anywhere. Status is shown with text badges, never with colour.
- Monochrome Material icons. Flat bordered cards, no shadows, no gradients.
- Font: Cairo (SIL Open Font License, see `assets/fonts/OFL.txt`).

## Run

Requirements: Flutter (stable, Dart ^3.14). Tested with Flutter 3.50.2.

```bash
flutter pub get
flutter run                  # pick an Android or iOS device
flutter run -d chrome        # quick look in a browser
```

Mock sign-in: choose a role on the first screen, type any valid Egyptian mobile number (`01012345678`), then any 6-digit code. Mock identities: the user is "طالب جامعة قنا", the craftsman is "أحمد علي" (plumbing and electrical).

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
- [docs/decisions.md](docs/decisions.md): each decision and why, plus open questions

## Screenshots

| | | |
| --- | --- | --- |
| ![welcome](docs/screenshots/01-welcome.png) | ![requests](docs/screenshots/04-user-requests.png) | ![offers](docs/screenshots/05-user-offers.png) |
| ![craftsman](docs/screenshots/07-craftsman-incoming.png) | ![work](docs/screenshots/09-craftsman-work.png) | ![admin](docs/screenshots/10-admin-dashboard.png) |
