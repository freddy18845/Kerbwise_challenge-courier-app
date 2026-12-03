# Decisions (Step 2: real conditions)

## How I tested

I ran `node courier-server.js --real` and drove it with scripts that follow the app's exact rules: all pages, the same money maths, one Idempotency-Key per delivery, retry on timeout/429/503, 409 `already_delivered` counted as success. I completed all 60 deliveries that way, then tested the hang on delivery 33 separately.

What I did not do: run the Flutter app on a phone or emulator in this environment. So "stop the server, get it back" is covered by the unit tests (timeout, then retry with the same key; queue survives a restart) and by the script, not by a device run. That check is still to do.

## What I found

1. The Instagram orders are different.All 20 send `amount` as a string (`"110.00"`) and a `scheduledAt` with no time zone (`2026-12-03T11:30:00`). Website orders send numbers (int or float) and a `Z` time. A cast to `double` throws on strings and also on whole numbers; one bad row blanked the whole list in Hannah's log.
2. Some completions fail on purpose, each differently:
- `503 unavailable` and `429 slow_down` (no `Retry-After`): try again later.
- `409 reassigned` (ids 14 and 26): the delivery belongs to someone else. Not a retry, not a success.
- Delivery 33's request hangs about 25 seconds. A 12-second timeout gives up first, but the server still records it.
3. Idempotency works, including the dangerous case.** I resent delivery 33 with the same key while the first request was still hanging: the server answered 200 with the same timestamps, and recorded it once. A resend with a different key got `409 already_delivered`. This is what the log shows going wrong: a retry with no key looked like a failure, so the app said "Error" for a delivery the customer had signed for.
4. The money maths is safe for every delivery in the data.** Every cash order (float, int and string amounts) was accepted with no 422, sending pence ÷ 100.
5. **`deliveredAt` is trusted blindly. I sent a date in 2030 and it was stored. Wrong phone clocks would put wrong times on the record.
6. 6 deliveries have no phone number (ids 4, 15, 26, 37, 48, 59). My first version showed a Call button that was silently greyed out.
7. The detail call can be slow (delivery 12 took longer than my 12 s limit once, then answered).
8. Restarting the mock wipes its memory. After a restart, deliveries the app had already sent show as "assigned" again. That is the mock, not a bug in the app, but it matters when testing "get signal back".

## What I fixed, in order of risk

Could lose a delivery
- The delivery is saved on the phone (ids and money only) before anything is sent, and stays on screen as "waiting to send" until the server confirms. It survives lost signal and the app being closed.
- Refusals a retry cannot fix (reassigned, unknown, refused) are kept and shown in a red banner for the office, never dropped.
- Found in my own audit: the retry loop stopped at the first failure, so **one stuck delivery could hold up every delivery behind it**. It now carries on past one failure and stops after two in a row (a dead zone), so it neither starves nor hammers.
- If the list cannot load, the screen now says how many delivered deliveries are saved and will send, instead of looking as if they were lost.
- The Delivered sheet could stay stuck on "Sending..." if anything unexpected was thrown. It now always recovers.

Could record the wrong money
- Money is whole pence everywhere. Cash orders need the exact amount typed, and the refusal says what was typed and what is needed. Paid orders send 0 and show no cash field.
- If the server disagrees with the list (422), nothing is recorded, the courier sees the office's figure, and the list is corrected.
- A repeat is always safe: one key per delivery, created once. A double tap cannot start a second request (the guard is set before any waiting).

Could mislead or break
- One unreadable row is skipped and counted in an amber banner; a failed refresh keeps the old list.
- `deliveredAt` is the phone's time corrected by the server's `Date` header, sent in UTC.
- A customer with no number shows "No phone number. Call the office." instead of a dead button.
- Customers' details are never saved on the phone. The only stored data is the unsent queue, which holds ids and money. The cost: if the app is closed with no signal, the list is not visible until signal returns, though the queue is not lost.
- Large text is respected, buttons are 60 px, state is shown in words as well as colour, and nothing polls. The list refreshes on pull-down and when the app returns to the front.

## What I chose to leave out

- Map, route, new-delivery notifications: they do not stop a courier losing a delivery or recording the wrong money. Notifications also need a push service.
- iPhone for Hannah: the Flutter code would run on iOS, but I did not set it up or test it. A read-only web page may suit her better.
- Saving the day's list for starting offline: needs a decision about customer data first.
- Sending when the app is closed: the queue is safe but only sends while the app is open. A background job is the next step.
- "Customer not home": the API has no status for it, and I would not invent one.
- Instagram's look: I kept it bold, white and high-contrast, not a copy.
- A real sign-in: the intro screen asks for a name. The API has only one shared token, so a password screen would check nothing.
- Fixing the time-zone guess:** see question 3.

## What I would ask Kerbwise

1. (Marcus)-When the customer is not home, what should the courier press, and what happens next? That needs a status in the API.
2. (Tomasz) - Can the Instagram tool send `amount` as a number and `scheduledAt` with a time zone, like the website? We cope today, but a source that changes format will surprise someone else.
3. (Tomasz) - Instagram times have no time zone. I read them as the phone's local time. Is that London time? It matters in summer, and on phones set to the wrong zone.
4. (Tomasz) - Should the server accept `deliveredAt` from a phone at all, or reject a time far from now? Today it accepts 2030.
5. (Tomasz) - What does `reassigned` mean in practice: does the courier still hold the parcel, and who is told? Today the app tells them to call the office.
6. (Tomasz) - Why do 6 customers have no phone number? Is there another way to reach them?
7. (Hannah) - If the courier has the cash and the system says a different amount, who decides? Today we refuse and show the office's figure.
8. (Hannah, Tomasz) - Can the day's list be kept on a phone, encrypted, so couriers can start in a dead zone? Should customer numbers be masked (for example, a call-through number)?
9. (Tomasz) - Can each courier get their own token, so sign-in is real and we know who marked what?
10. (Marcus) - How many couriers are on pay-as-you-go data, and is pull-down refresh enough, or do they expect new deliveries to appear by themselves?