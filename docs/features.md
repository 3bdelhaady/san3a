# Features by role

Legend: **Done** = works on mock data. **Mock** = placeholder until Firebase.

## All roles

- Welcome screen: choose user, craftsman or admin. Done
- Phone number entry with Egyptian number validation. Done
- OTP screen (6 digits). Mock: any 6 digits are accepted.
- Sign out. Done

## User (عميل)

- My requests list with status badges and offer count. Done
- Post a request: specialty, area, description, up to 5 photos. Done. Photos are Mock (a placeholder tile is added).
- Request details with the offers sorted by price, lowest first. Done
- Pick one offer. The other offers are closed and the request becomes "قيد التنفيذ". Done
- Chat with a craftsman from his offer. Text only. Done on mock data
- Confirm the job is done and paid in cash. Done
- Online payment button. Disabled, no gateway.
- Cancel an open request. Done
- File a complaint after a job. Done

## Craftsman (صنايعي)

- Incoming requests: only open requests that match his specialties and areas, with filters. Done
- Request details and send a price offer with a note. Done
- My work: dues balance, current commission rate, jobs in progress, offers waiting, finished jobs, account movements. Done
- Chat with the user. Done
- Sign-up with specialties and areas: not built yet (see open questions).

## Admin (مشرف)

- Dashboard with counters. Done
- Craftsmen: approve, reject, suspend, record that dues were paid. Done
- Specialties and areas: add and remove. Done. The seed lists are placeholders.
- Commission percentage (0 to 100, starts at 0). Done
- All requests, read only, with a status filter. Done
- Complaints: view and mark as solved. Done
