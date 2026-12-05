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
    widgets/widgets.dart    StatusBadge, AppCard, EmptyState, InfoNote, PhotoTile, filters, helpers
  data/
    models.dart             plain data classes and enums
    ledger.dart             commission and dues math (pure functions)
    mock_data.dart          seed data
    app_state.dart          in-memory store + AppScope (InheritedNotifier)
  features/
    auth/                   welcome, phone entry, OTP, profile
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

`AppState` (a `ChangeNotifier`) holds all mock data and every action (post request, send offer, pick offer, complete job, approve craftsman, set commission, and so on). `AppScope` exposes it to widgets. Screens never change data directly; they call methods on `AppState`.

This class is the single seam for Firebase. In the next step its data and methods move behind repository interfaces (for example `RequestRepository`, `OfferRepository`) with Firestore implementations, and `AppState` keeps only session and UI state. Models get `fromMap` and `toMap`.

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
- Request expiry is computed from `ServiceRequest.openedAt` and `AppState.requestLifetime` (7 days). The `requests` getter marks stale open requests as `expired` before returning, so all screens agree. `reopenRequest` resets `openedAt`. With Firebase this becomes a scheduled function or a read-time check.
- Ratings are a list of `Rating` records (request, side, target, stars, comment). `rate` checks that the job is done, stars are 1 to 5, and the side has not rated yet. `craftsmanRating` returns average and count from customer ratings.
- `withdrawOffer` only works for the craftsman's own pending offer on an open request.

## Planned data model for Firebase (next step, for discussion)

Collections: `users`, `craftsmen`, `requests` (with `offers` and `messages` subcollections or separate collections), `complaints`, `ledger`, `config` (commission, specialties, areas). Not final.

## App identity

- Android `applicationId` and `namespace`: `com.san3a.app` (`MainActivity` is in `android/app/src/main/kotlin/com/san3a/app/`).
- iOS bundle identifier: `com.san3a.app` (tests target: `com.san3a.app.RunnerTests`).
- Launcher name on both platforms: the Arabic app name, set in `AndroidManifest.xml` (`android:label`) and `Info.plist` (`CFBundleDisplayName`).
- Register the Firebase Android and iOS apps with `com.san3a.app`.
