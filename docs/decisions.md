# Decisions

Each decision, who made it, and why. "Owner" means the project owner. "Assumption" means the developer chose it and it needs confirmation.

## Fixed by the owner

1. **Flutter, Android and iOS.** One codebase for both phones.
2. **Arabic only, right to left.** The audience is Arabic speaking. No translation layer, so the UI stays simple. The locale is fixed to `ar_EG`.
3. **Black and white identity, very simple UI.** One palette with no accent colour, monochrome icons, text badges instead of coloured status chips, nothing decorative. Less to build and to maintain, and a clear identity.
4. **Three account types: admin, craftsman (صنايعي), user.** Each has its own area of the app and its own tab bar.
5. **Matching by offers.** A user posts a request with specialty, area and photos. Craftsmen send price offers. The user compares them and picks one. The user stays in control of price and choice.
6. **Commission is a percentage set by the admin, starting at 0%.** Lets the platform start free and charge later without a release.
7. **Cash jobs record a due.** The craftsman gets the cash, and the commission is recorded as a due on his account, settled later.
8. **Online payments deduct the commission immediately and clear outstanding dues first.** Dues are taken from the first online money that comes in.
9. **No real payment gateway for now.** The payment button is in the UI and disabled. This keeps the UI ready without the legal and technical weight of a gateway.
10. **Backend will be Firebase, not wired yet.** Step 1 is the UI on mock data so the flows can be reviewed first.
11. **The service targets Qena University students.** The seed areas and copy are written for that audience.
12. **Everything is documented inside the project.** README and `docs/`.

## Assumptions made while building step 1 (please confirm)

- **App name:** shown as "صنعة" (Arabic for San3a). The repo and package are `san3a`.
- **Specialties and areas** are placeholder lists, editable by the admin. Specialties: سباكة، كهرباء، نجارة، نقاشة، تكييف وتبريد، حدادة وألوميتال، سيراميك وبلاط، صيانة أجهزة منزلية. Areas: placeholder names for Qena.
- **Who confirms a cash job:** the user taps "تم التنفيذ والدفع كاش". The craftsman has no button for it.
- **Online split order:** dues first, then this job's commission, then the rest to the craftsman. If the payment cannot cover both, the uncovered commission becomes a due.
- **Commission rate changes** apply to jobs completed after the change.
- **Craftsman approval:** a craftsman can be pending, approved or suspended. The mock craftsman is already approved. Pending craftsmen are managed by the admin. How a new craftsman signs up (name, specialties, areas, ID or documents) is not built yet.
- **Offers:** one offer per craftsman per request, price in whole Egyptian pounds, no editing or withdrawing yet.
- **Photos** are placeholder tiles. Real upload needs Firebase Storage and `image_picker`.
- **Digits** are shown as Western digits (0-9).
- **Mock sign-in** accepts any 6-digit code. Admin sign-in is available from the first screen only because there is no backend; it must be removed when real auth is added.
- **Packages:** only routing and localization packages. State is a plain `ChangeNotifier`.

## Open questions for the next step

- How does a craftsman sign up and what does the admin check before approving?
- Is there a rating or review after a job?
- Can an offer be edited or withdrawn? Does a request expire?
- Is a complaint tied to suspending a craftsman automatically, or is it the admin's call?
- Are the chat messages kept after the job is done?
