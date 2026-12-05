# Firebase setup

Project id: `san3a-6c386`. Android package: `com.san3a.app`.

## What works only after two steps

- **Firestore rules.** Until `firestore.rules` is deployed, the database uses its default rules. In production mode the default denies everything, so sign-in works but the app cannot read or write data. In test mode everything is open for 30 days.
- **SHA-1 fingerprint.** Phone sign-in on Android fails until the SHA-1 of the key that signed the build is added to the Android app in the console. Every machine has its own debug key, so each developer who runs `flutter run` adds his own (step 2 below).

Other limits: the free plan sends about 10 SMS a day; for more, add test phone numbers (step 3) or move to the paid plan.

## What the code expects

| Service | Used for |
| --- | --- |
| Authentication, Phone provider | sign-in with an SMS code |
| Cloud Firestore | all data (see the data model in architecture.md) |

Version 1 has no photos, so Cloud Storage is not used and no paid plan is needed for it (decision 22).

## First-run order

1. Deploy the rules and add the SHA-1 (below). Phone sign-in and the Firestore database are already enabled.
2. Run the app and sign in with any phone. The first launch on a new project writes the starting specialties, areas and a 0% commission into `config/app`, so the pickers are filled for whoever opens the app first. No admin step is needed for that.
3. To use the admin area, make an admin (step 7 below).

## Steps in the Firebase console

1. **Authentication > Sign-in method:** turn on **Phone**.
2. **Android app settings > SHA certificate fingerprints:** add the SHA-1 and SHA-256 of the key that signs the app. Phone sign-in on Android does not work without them. For a debug build: `cd android && ./gradlew signingReport`. For a release build use the release key, or the Play app signing key once the app is on Google Play. Then download `google-services.json` again and replace `android/app/google-services.json` (the new file lists the OAuth clients).
3. **Authentication > Settings > Phone numbers for testing (optional):** add test numbers with fixed codes to develop without sending SMS.
4. **Firestore Database:** create the database in production mode (the rules below replace the default).
5. **API key:** in Google Cloud console > APIs and Services > Credentials, restrict the Android API key to the package `com.san3a.app` and its SHA-1.
6. Deploy the rules (next section).
7. **Make the first admin:** open the app, sign in with the admin's phone, then in Firestore open `users/<his uid>` and change `role` from `user` to `admin`. Sign out and in again.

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

- The rules were written and reviewed but not run against the Firebase emulator here. Deploy them to the project and click through each role once (customer posts a request, matching craftsman sees it and offers, customer picks, completes the job, both rate, admin approves a new craftsman). A craftsman's request list depends on a rule that reads his own record, which the emulator or a real device will confirm.
- Money is written by the customer's app when he confirms a job. The rules limit it to adding to the craftsman's `dues` and `jobsDone` and to ledger entries for his own request, but a modified app could still write wrong amounts. Moving `completeJob` into a Cloud Function later closes that gap (decision 21).
- A craftsman's phone number is stored on his `craftsmen` record, which signed-in customers can read for approved craftsmen. If that should be private, move it to a separate collection.
- Expiry of requests after 7 days is computed when the app reads them. A request is written back as open until the customer reopens it, and craftsmen never see an expired request.

## iOS later

1. In the Firebase console add an iOS app with bundle id `com.san3a.app`.
2. Download `GoogleService-Info.plist` and add it to `ios/Runner/` in Xcode (target Runner).
3. Phone sign-in on iOS needs the app's reverse client id as a URL scheme (`REVERSED_CLIENT_ID` from the plist, Runner > Info > URL Types) and push notifications set up with an APNs key uploaded in Firebase (Project settings > Cloud Messaging). Without APNs, Firebase falls back to a reCAPTCHA page.

## SMS region policy

Firebase blocks SMS to regions that are not allowed. If sign-in fails with
`auth/operation-not-allowed`, open Authentication > Settings > SMS region
policy and allow Egypt.

## Reading sign-in errors

Debug builds show the raw error code under the Arabic message:

- `auth/...` while sending the code: SMS problem (region policy, SHA-1, phone
  sign-in disabled).
- `auth/...` after typing the code: the code was rejected.
- `firestore/permission-denied` or `firestore/not-found` right after a correct
  code: sign-in worked, but the user record could not be read or created.
  Deploy `firestore.rules` and make sure the Firestore database exists.

Release builds show the Arabic message only.
