# Decisions

Each decision and why. "Owner" means the project owner. Items under "Assumptions" were chosen by the developer; the ones marked confirmed were later approved by the owner.

## Fixed by the owner

1. **Flutter, Android and iOS.** One codebase for both platforms.
2. **Arabic only, right to left.** The audience is Arabic speaking. No translation layer keeps the code simple. The locale is fixed to `ar_EG`.
3. **Black and white identity, very simple UI.** One palette with no accent colour, monochrome icons, text badges instead of coloured status chips, nothing decorative. Less to build and maintain, clear identity.
4. **Three account types: admin, craftsman, user.** Each has its own area of the app and its own tab bar.
5. **Matching by offers.** A user posts a request with specialty, area and photos. Craftsmen send price offers. The user compares and picks one. The user keeps control of price and choice.
6. **Commission is a percentage set by the admin, starting at 0%.** The platform can start free and charge later without a release.
7. **Cash jobs record a due.** The craftsman receives the cash. The commission is recorded as a due on his account and settled later.
8. **Online payments deduct the commission immediately and clear outstanding dues first.** Order: dues, then this job's commission, then the rest to the craftsman. If the payment cannot cover both, the uncovered commission becomes a due. (Order confirmed by the owner.)
9. **No real payment gateway for now.** The payment button is in the UI and disabled. This keeps the UI ready without the legal and technical weight of a gateway.
10. **Backend will be Firebase, not wired yet.** Step 1 is the UI on mock data so the flows can be reviewed first.
11. **The service targets Qena University students.** Seed areas and copy are written for that audience.
12. **Everything is documented inside the project, in English.** README and `docs/`. No Arabic prose in the documentation; Arabic appears only as UI strings in the app code.
13. **Craftsman registration needs admin approval.** A craftsman signs up with an ID photo and a personal photo, then waits. The admin approves, or rejects with a reason. A craftsman sees no requests before approval. A rejected craftsman sees the reason and can resubmit. (Built.)
14. **No guest quick-request and no voice notes.** Sign-in is by mobile number and OTP only. This avoids extra scope with little benefit.
15. **Star ratings after a completed job stay.** Both sides rate once the customer has confirmed the job: 1 to 5 stars and an optional comment (140 characters). The customer rates the craftsman, the craftsman rates the customer. The craftsman's average and count show on his offer cards. Only customer ratings count toward a craftsman's average. (Built.)
16. **The customer confirms that a job is done and paid in cash.** The craftsman has no button for it. (Confirmed by the owner.)
17. **The app display name is the Arabic word for "craft".** (Confirmed by the owner.)
18. **Offers can be withdrawn before the customer picks.** Decided by the project lead so the owner is not asked. A craftsman withdraws his own pending offer while the request is open. A withdrawn offer disappears from the customer's list and cannot be picked. Offers are not editable for now; to change a price he withdraws and sends a new offer. Why: removes a wrong price without adding an edit history. (Built.)
19. **Requests expire after 7 days if nobody is picked.** Decided by the project lead so the owner is not asked. The 7 days count from posting or the last reopen. An expired request is hidden from craftsmen, shows an "expired" badge to the customer, and can be reopened with one tap, which starts a new 7 days and keeps its offers. A request with a picked offer never expires. Why: keeps the craftsmen's list fresh without the customer losing the request. (Built.)

## Assumptions made in step 1

- **Specialties and areas** are placeholder lists, editable by the admin. Specialties: plumbing, electrical, carpentry, painting, air conditioning and cooling, metalwork and aluminium, tiling and ceramics, home appliance repair. Area names are placeholders for Qena.
- **Commission rate changes** apply to jobs completed after the change.
- **Craftsman status** is pending, approved or suspended. The mock craftsman is already approved.
- **Offers:** one offer per craftsman per request, price in whole Egyptian pounds, no edit or withdraw yet.
- **Photos** are placeholder tiles. Real upload needs Firebase Storage and `image_picker`.
- **Digits** are shown as Western digits (0-9).
- **Mock sign-in** accepts any 6-digit code. Admin sign-in is on the first screen only because there is no backend; remove it when real auth is added.
- **Packages:** routing and localization only. State is a plain `ChangeNotifier`.

## Open questions for the next step

- Should an offer be editable (instead of withdraw and resend)?
- Should a customer get a notification before a request expires?
- Does a complaint suspend a craftsman automatically, or is it the admin's call?
- Are chat messages kept after the job is done?
- Can a rating be edited or reported? Should ratings be shown to the rated customer?
