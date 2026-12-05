# Architecture

## Layout

```
lib/
  main.dart                 entry point
  app.dart                  MaterialApp.router, fixed ar_EG locale (RTL), theme
  core/
    strings.dart            shared UI strings (roles, statuses)
    theme/                  app_colors.dart (the only palette), app_theme.dart
    router/                 app_router.dart (all routes), role_shell.dart (tab bar)
    widgets/widgets.dart    StatusBadge, AppCard, EmptyState, InfoNote, filters, helpers
  data/
    models.dart             plain data classes and enums
    ledger.dart             commission and dues math (pure functions)
    mock_data.dart          seed data
    app_state.dart          working copy of the data, session, all actions + AppScope
    backend.dart            Backend interface, LocalBackend (demo), InMemoryBackend (tests)
    firebase_backend.dart   Firebase Auth (email and password) and Firestore implementation
    serialization.dart      model <-> Firestore map conversion
  features/
    auth/                   welcome, sign in and sign up, profile
    user/                   requests list, new request, request details and offers
    craftsman/              incoming requests, offer form, my work and dues
    admin/                  dashboard, craftsmen, requests, complaints, settings, catalogs
    chat/                   chat list and chat screen
test/                       unit and widget tests
tool/screenshots_test.dart  generates docs/screenshots
```

Packages: `go_router` (routing), `intl`, `flutter_localizations`, `material_ui` (Material widgets, the package the current Flutter template uses). Nothing else, on purpose.

## Navigation

`go_router` with one `StatefulShellRoute` (bottom tab bar) per role:

- User: my requests, chats, profile
- Craftsman: incoming requests, my work, chats, profile
- Admin: dashboard, craftsmen, requests, complaints, settings

Full-screen routes above the tabs: new request, chat. The router `redirect` sends a signed-out person to the welcome screen and keeps each role inside its own area.

## State

`AppState` (a `ChangeNotifier`) holds the working copy of the data and every action (post request, send offer, pick offer, complete job, approve craftsman, set commission, and so on). `AppScope` exposes it to widgets. Screens never change data directly; they call methods on `AppState`.

### The backend seam

`AppState` talks to the cloud only through one small interface:

- `Backend` (`lib/data/backend.dart`): email and password sign-in, password reset, id generation, `getDoc`, `watch` (live queries) and `commit` (atomic batches). `FirebaseBackend` is the real one. `InMemoryBackend` behaves like it for tests. `LocalBackend` is the offline demo.

Flow in cloud mode:

1. The auth stream gives the account id. `AppState` reads `users/{uid}`; if it does not exist it creates it with the role picked on the first screen (user or craftsman only). The role in the record decides the area of the app. There is no admin button: an admin is made by editing the role in the console.
2. Per role, `AppState` starts the live queries that the security rules allow (see below) and fills its lists from them.
3. Each action changes the local copy first, so the screen reacts at once, then sends the change with `commit`. The next snapshot replaces the local copy. A refused write shows a short message.

Version 1 has no photos. `ServiceRequest.photoUrls` and `Craftsman.documentUrls` are optional lists in the data model so photos can be added later, but no screen or code path uses them.

### Queries and the rules

Rules do not filter results, so every query must be provable from its own conditions. Because of that:

- a customer listens to `requests where userId == uid` and `offers where requestUserId == uid`;
- an approved craftsman listens to one query per (specialty, area) pair of his own, `status == open`, plus `requests where offerCraftsmanIds contains uid`, so he keeps reading the requests he offered on;
- offers, messages and ledger entries carry the account ids they belong to (`requestUserId`, `userId`, `craftsmanId`);
- ratings use the id `<requestId>_<role>`, so each side rates once.

The admin listens to whole collections. The access model is in [firebase-setup.md](firebase-setup.md).

## Money rules

All money math is in `lib/data/ledger.dart`, pure and unit tested, so it can move to a Cloud Function unchanged.

- `commissionFor(price, rate)`: commission of one job. The rate is a percentage set by the admin, 0% at the start.
- Cash job: `AppState.completeJob(..., cash)` adds the commission to the craftsman's `dues` and writes a ledger entry. At 0% nothing is recorded.
- Online job: `splitOnlinePayment` clears outstanding dues first, then takes this job's commission, and the rest is the craftsman's payout. If the payment is too small for both, the uncovered part of the commission stays as a due.
- The admin can record that a craftsman paid his dues (`settleDues`).
- There is no payment gateway. The online button is visible and disabled. The online branch exists in code and tests so it is ready.

## Registration, expiry, ratings

- `AppState.currentCraftsmanId` is set at sign-in by matching the phone to a craftsman. When there is no match he is new and the router sends him to the registration form. The router redirect also keeps a pending, rejected or suspended craftsman on the status screen, and only an approved craftsman reaches requests, work and chats.
- `submitRegistration` creates the account (or resubmits a rejected one) as `pending`. `rejectCraftsman` requires a reason.
- Request expiry is computed from `ServiceRequest.openedAt` and `AppState.requestLifetime` (7 days). The `requests` getter marks stale open requests as `expired` before returning, so all screens agree. `reopenRequest` resets `openedAt`. With Firebase it is still a read-time check, so a request that expired is not written back until the customer reopens it.
- Ratings are a list of `Rating` records (request, side, target, stars, comment). `rate` checks that the job is done, stars are 1 to 5, and the side has not rated yet. `craftsmanRating` returns average and count from customer ratings.
- `withdrawOffer` only works for the craftsman's own pending offer on an open request.

## Firestore data model

| Collection | Document id | Content |
| --- | --- | --- |
| `users` | account id | `role`, `phone`, `createdAt` |
| `craftsmen` | account id | name, phone, specialties, areas, status, rejection reason, `documentUrls` (unused), `dues`, `jobsDone` |
| `requests` | generated | owner, specialty, area, description, `photoUrls` (unused), status, dates, picked offer, `offerCraftsmanIds`, payment method |
| `offers` | generated | request, request owner, craftsman, price, note, status |
| `messages` | generated | offer, both account ids, sender, text, time |
| `ledger` | generated | craftsman, request, type, amount, time |
| `ratings` | `<requestId>_<role>` | request, side, writer, rated id, stars, comment |
| `complaints` | generated | request, writer, names, text, status |
| `config` | `app` | `specialties` and `areas` (lists of id and name), `commissionPercent` |

Dues and the job count are changed with increments, so two jobs that finish together cannot overwrite each other. The first person to open the app on a new project, of any role, writes the starting specialties, areas and a 0% commission into `config/app` (only what is missing is filled). After that only an admin can change that document, from the catalogs and settings screens.

## App identity

- Android `applicationId` and `namespace`: `com.san3a.app` (`MainActivity` is in `android/app/src/main/kotlin/com/san3a/app/`).
- iOS bundle identifier: `com.san3a.app` (tests target: `com.san3a.app.RunnerTests`).
- Launcher name on both platforms: the Arabic app name, set in `AndroidManifest.xml` (`android:label`) and `Info.plist` (`CFBundleDisplayName`).
- Firebase apps are registered with `com.san3a.app`. Android uses `android/app/google-services.json`. iOS needs its own `GoogleService-Info.plist` (see firebase-setup.md).
