Review: "Add the Delivered button" (Kwesi)
Thanks Kwesi. The button works on the happy path, and I can see why it felt fine on your phone: good signal, one phone, and the first 25 deliveries. The problems below only appear on a courier's phone in a bad-signal area on a busy day, and three of them are in Hannah's report today.
How I ranked them: by the harm to a courier and a customer. A lost delivery or wrong money in the books is worse than a screen that fails and can be retried.
Blocks the merge: 1, 2, 3 and 4. In 5, the `print(res.body)` line must also go before merging (one line). The test rewrite can follow, but before the next feature.

 1. The row disappears before the server agrees, and nothing is saved (blocks)
`deliver` removes the row, then calls the server. If every try fails, the courier sees "Error", the delivery is gone from the screen, and nothing on the phone remembers it. A parcel was handed over and nobody can see that it was not recorded. That is the worst outcome this app can have.
Fix: save the delivery on the phone first (ids and money only, no customer details). Show it as "waiting to send" and keep trying until the server confirms. Anything the server refuses for good (for example, reassigned to another courier) must stay visible for the office, not vanish.
Remember: don't tell the user it worked until the server has said so, or until it is safely stored somewhere that will keep trying.

 2. Retrying 5 times with no `Idempotency-Key` (blocks)
`markDelivered` loops 5 times with no pause, no key, and no look at the status code.
- If the first request gets through but the answer is lost, tries 2 to 5 are refused with 409 "already delivered". The code only accepts 200, so it reports failure for a delivery that **succeeded**. That is the log at 15:12 (no answer after 30 s, then four 409s, then "Error"): the customer had signed, and the app said it failed.
- This API happened to refuse repeats. Another API could record the delivery twice. Don't rely on luck.
- Five instant attempts also hammer a system that has just said "busy" (429/503).

Fix: one key per delivery, created once and reused on every try. Treat 200 and 409 `already_delivered` as success. Retry only on network errors, timeouts, 429 and 5xx, with a growing pause.

Remember: a retry is only safe if the server can recognise it as the same request. Also, a refusal can mean "already done", which is good news, so read the status code and the reason before deciding.

 3. The wrong money is sent, and the courier is never asked (blocks)
`markDelivered(d.id, d.amount)` sends the order total as the cash for every delivery.
- Paid-online orders must send 0, so they get 422 `cash_mismatch` five times.
- Cash orders record whatever the list says, which defeats Hannah's goal: the courier must type what they collected, so mistakes are caught.
- `amount` is a `double`, and the code does `as double`. The API sends `40` (an int) for some orders and `"110.00"` (a string) for Instagram orders. Either throws, and one bad row clears the whole list.
My reading of Hannah's log: at 15:07 the first page is ids 31 to 55, and the app logs the String-to-double error and "list cleared". Once a courier finishes the earlier orders, page one fills with Instagram orders, and the screen goes blank. I have one phone's log, so I'm treating that as the likely cause, not a proven one.
Fix: keep money in whole pence (never `double`), parse numbers and strings, skip and report a single unreadable row instead of failing the whole list, and ask for the cash, with an exact match and a clear message, on cash orders only.

Remember: never trust the shape of data you don't control, and never do arithmetic on money with floating point.

## 4. The list is wrong and expensive (blocks)
- `limit=50&page=1`: the API allows at most 25 and has no `page`. Couriers see 25 of 60 deliveries. Paging uses `after` with the `next` value.
- Reloading every 2 seconds is 1,800 requests an hour on pay-as-you-go data. It drains old batteries and replaces the list under the courier's thumb while they tap. The timer is also never cancelled in `dispose`, and `load()` can call `setState` after the screen has gone.
- `load()` has no error handling, and a failure clears the list (the log says "list cleared").

Fix: load all pages once, refresh on pull-down and when the app returns to the front, and keep the old list when a refresh fails.

Remember: read the API notes, and decide what happens when a call fails before you write the call.

 5. The test proves nothing, and the app logs customer data (fix before the next change)
- `print(res.body)` writes every customer's name, address and phone number into the phone's log. Phones get lost and logs get exported (that is how we have this one). Remove it now.
- The only test waits 3 real seconds against the real network and checks that some `ListTile` exists. It never taps Delivered, and it fails on any machine without the API. Test behaviour with a fake HTTP client: wrong cash refused, paid sends 0, double tap sends one request, a timeout then a retry sends the same key.

Remember: a test should fail when the behaviour breaks. If it can't, it isn't protecting anything.

 Smaller things

- Font size 14 for the name: several couriers use large text. Leave sizes to the phone's setting, and make the Delivered button big enough for gloves.
- `DateTime.now().toIso8601String()` on a local time carries no time zone, and some phones have the wrong clock. Send UTC, corrected using the server's `Date` header.
- The token is hard-coded and `http://` is used: fine for the mock, but note it.
- `ScaffoldMessenger.of(context)` after an `await`: check `mounted` first.
- Show the phone number only where it is needed (the detail screen).
- Not in this PR, but in the log: the app starts with a "cached list" from the evening before, so customer names, addresses and numbers sit on the phone overnight. Worth a separate ticket.