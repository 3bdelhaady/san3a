# Features by role

Legend: **Done** = works. Everything is stored in Firebase; the offline demo build uses mock data.

## All roles

- Welcome screen: choose customer or craftsman. Admins sign in the same way and are sent to the admin area by their record. Done
- Sign in and sign up with email and password, with a forgot-password email. The phone number (Egyptian validation) is typed at sign-up and not verified. Done
- The demo build only asks for a demo phone. Done
- Sign out. Done

## User

- My requests list with status badges and offer count. Done
- Post a request: specialty, area, text description. Done. No photos in version 1.
- Request details with the offers sorted by price, lowest first. Done
- Pick one offer. The other offers are closed and the request becomes "in progress". Done
- Chat with a craftsman from his offer. Text only. Done on mock data
- Confirm the job is done and paid in cash. Done
- "Pay online (soon)" button. Visible and disabled, no gateway.
- Cancel an open request. Done
- An open request shows how many days are left. It expires after 7 days without a pick, shows an "expired" badge, and the user reopens it with one tap (new 7 days, existing offers stay). Done
- Rate the craftsman (1 to 5 stars, optional comment up to 140 characters) after the job is done, once per job. Done
- Offer cards show the craftsman's average rating and rating count. Done
- File a complaint after a job. Done

## Craftsman

- Incoming requests: only open requests that match his specialties and areas, with filters. Done
- Request details and send a price offer with a note. Done
- My work: dues balance, current commission rate, jobs in progress, offers waiting, finished jobs, account movements. Done
- Chat with the user. Done
- Registration: name, specialties, areas, phone (the signed-in one). Then "pending approval". Done
- Until approved he sees only the status screen: no requests, offers or chats. Done
- Rejected: sees the admin's reason, can edit the form and resubmit. Done
- Withdraw his own offer while it is pending and the request is open. No editing; after withdrawing he can send a new offer. Done
- Rate the customer (1 to 5 stars, optional comment) after the job is done, once per job. Done
- Shows his own average rating and count in "my work". Done

## Admin

- Dashboard with counters. Done
- Craftsmen: approve, reject (a reason is required), suspend, record that dues were paid. Filters include pending, approved, rejected, suspended. Done
- Specialties and areas: add and remove. Done. The seed lists are placeholders.
- Commission percentage (0 to 100, starts at 0). Done
- All requests, read only, with a status filter (includes expired). Done
- Complaints: view and mark as solved. Done
