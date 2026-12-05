# Firebase setup

Project id: `san3a-6c386`. Android package: `com.san3a.app`.

## What must be true on the Firebase side

- **Email/Password sign-in is on.** Authentication > Sign-in method > Email/Password > Enable. Without it, sign-up fails with `auth/operation-not-allowed`.
- **The Firestore database exists and `firestore.rules` is deployed.** Until the rules are deployed, the database uses its default rules. In production mode the default denies everything, so sign-in works but the app cannot read or write data.

Sign-in is by email and password. It needs no SMS, no billing account, no SHA-1 and no Play Integrity setup. Phone number sign-in was dropped because Firebase refuses to send SMS on a project without a billing account (`BILLING_NOT_ENABLED`). The phone number is a profile field the person types. It is not verified.

## What the code expects

| Service | Used for |
| --- | --- |
| Authentication, Email/Password provider | sign-in, sign-up, password reset email |
| Cloud Firestore | all data (see the data model in architecture.md) |

Version 1 has no photos, so Cloud Storage is not used and no paid plan is needed (decision 22).

## First-run order

1. Turn on the Email/Password provider and deploy the rules (below).
2. Run the app and tap "no account? sign up". The first launch on a new project writes the starting specialties, areas and a 0% commission into `config/app`, so the pickers are filled for whoever opens the app first.
3. To use the admin area, make an admin (step 4 below).

## Steps in the Firebase console

1. **Authentication > Sign-in method:** turn on **Email/Password** (the first switch, not "email link").
2. **Firestore Database:** create the database in production mode (the rules below replace the default).
3. Deploy the rules (next section).
4. **Make the first admin:** open the app and sign up (any account type) with the admin's email. In the console open Firestore Database > `users` > the document whose `phone` matches, and change `role` to `admin`. Sign out and in again. The `users` document id is the account's uid, also shown in Authentication > Users.
5. **Password reset:** the reset email is sent by Firebase from the project's default template. No setup is needed. To change the wording, edit Authentication > Templates > Password reset.
6. **Optional, API key:** in Google Cloud console > APIs and Services > Credentials, restrict the Android API key to the package `com.san3a.app`.

## Deploying the rules

The rules are in the repo: `firestore.rules`. `firebase.json` and `.firebaserc` point at the project.

```bash
npm install -g firebase-tools
firebase login
firebase deploy --only firestore:rules,firestore:indexes
```

Or paste the file contents in the console under Firestore > Rules. The queries in the app use equality conditions only, so no composite index is needed.

## Who can see and do what

| Data | Customer | Craftsman | Admin |
| --- | --- | --- | --- |
| `users` | own record (role cannot change) | own record | all |
| `requests` | his own | open requests that match one of his specialties and one of his areas, and every request he sent an offer on | all |
| `offers` | offers on his requests, can pick one | his own, can withdraw while pending | all |
| `messages` | his threads | his threads | none |
| `craftsmen` | approved ones | his own record, can resubmit when rejected | all, approves or rejects |
| `ledger` | none | his own entries | all |
| `ratings` | customer ratings of everybody, and ratings about him | customer ratings, and his own | all |
| `complaints` | can file one | none | read and resolve |
| `config/app` (specialties, areas, commission) | read; the first launch of a new project creates it | same | read and edit |

## Limits to know

- The sign-in and registration writes were tested against the rules in the emulator. The rest of the rules were not. Click through each role once on a real project (customer posts a request, matching craftsman sees it and offers, customer picks, completes the job, both rate, admin approves a new craftsman).
- Money is written by the customer's app when he confirms a job. The rules limit it to adding to the craftsman's `dues` and `jobsDone` and to ledger entries for his own request, but a modified app could still write wrong amounts. Moving `completeJob` into a Cloud Function later closes that gap (decision 21).
- A craftsman's phone number is stored on his `craftsmen` record, which signed-in customers can read for approved craftsmen. If that should be private, move it to a separate collection.
- Expiry of requests after 7 days is computed when the app reads them. A request is written back as open until the customer reopens it, and craftsmen never see an expired request.

## iOS later

1. In the Firebase console add an iOS app with bundle id `com.san3a.app`.
2. Download `GoogleService-Info.plist` and add it to `ios/Runner/` in Xcode (target Runner).
3. Email and password sign-in needs nothing else on iOS.

## Reading sign-in errors

Debug builds show the raw error code under the Arabic message. There are three different failures:

- Account not created (sign up): `auth/email-already-in-use`, `auth/weak-password`, `auth/invalid-email`, or `auth/operation-not-allowed` (Email/Password is not turned on).
- Email or password refused (sign in): `auth/invalid-credential`. Firebase uses this one for both an unknown email and a wrong password.
- Signed in, but the user record failed: `firestore/permission-denied` or `firestore/not-found`. Deploy `firestore.rules` and make sure the Firestore database exists.

Release builds show the Arabic message only.

## Testing the rules

`tool/rules_test/run.sh` runs the documents the sign-in and registration path writes against `firestore.rules` in the Firestore emulator. It needs Java 11 or newer, node, and `npm i firebase-tools@13 @firebase/rules-unit-testing firebase` in `~/rt`.
