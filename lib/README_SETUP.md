# Kerbwise courier app

Built with **Flutter** (Dart, Material 3, `provider` for state). Android first.

You can have it running in about 10 minutes. You need three things installed:

- **Flutter 3.22 or newer** (`flutter doctor` should show Android toolchain with a tick)
- **An Android emulator, or a phone with USB debugging on**
- **Node 18 or newer** (for the mock API; it needs no packages)

## 1. Start the API

In the folder that has `courier-server.js`:

Calm system (Step 1):

```bash
node courier-server.js
```

Busy-day behaviour (Step 2). Stop the first one with Ctrl+C, then:

```bash
node courier-server.js --real
```

Run one command at a time. The server keeps that terminal tab busy, so open a second tab (Cmd+T on a Mac) for `flutter run` and everything else. It listens on port 4000. Stop it with Ctrl+C. **It keeps everything in memory, so restarting it resets all deliveries to "assigned".**

## 2. Set up the app (once)

From the project folder:

```bash
bash tool/setup_android.sh
```

That creates the `android/` folder and adds three things to `AndroidManifest.xml`: internet permission, plain-`http` traffic (the mock is not https), and permission to open the phone dialler. Then it runs `flutter pub get`.

**No bash or python3 (for example plain Windows)?** Do it by hand:

```bash
flutter create --platforms=android --project-name courier --org uk.kerbwise .
flutter pub get
```

Then open `android/app/src/main/AndroidManifest.xml` and make these three edits:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <queries>
        <intent>
            <action android:name="android.intent.action.DIAL"/>
            <data android:scheme="tel"/>
        </intent>
    </queries>
    <application
        android:usesCleartextTraffic="true"
        ... (leave the rest as generated)>
```

If `flutter create` made `test/widget_test.dart`, delete it: it is the generated sample and does not apply here.

## 3. Run it

**Android emulator** (it reaches your computer at `10.0.2.2`, which is the default):

```bash
flutter run
```

**A real phone**, on the same Wi-Fi as your computer:

1. Turn on Developer options and USB debugging, plug it in, and check `flutter devices` lists it.
2. Find your computer's address (for example `192.168.1.20`) and let port 4000 through your firewall.
3. Run:

```bash
flutter run --dart-define=BASE_URL=http://192.168.1.20:4000
```

To change the token: `--dart-define=API_TOKEN=...` (default `courier-demo-token`).

### What you will see

1. An intro with three swipeable pages (Next / Skip). On the last page, type a name and tap **Get started**.
2. The list: a line saying "60 deliveries today", **To do** and **Done** tabs, a search box, and 25 rows at a time (scroll, or tap "Show more").
3. Tap a delivery: address, what is due, **Call**, and **Delivered**. Cash orders ask for the exact amount; paid orders do not.

### Try the Step 2 scenario

Start `node courier-server.js --real`, then in the app: scroll the whole list, complete one cash and one paid delivery, **stop the server**, mark another delivery (it shows "waiting to send"), **start the server again**, and watch it go through once. After a server restart the mock forgets what it recorded, so delivered items show as "assigned" again. That is the mock, not the app.

## Tests

```bash
flutter test
```

No emulator or API needed; the tests use a fake HTTP client.

| File | Covers |
|---|---|
| `test/delivered_test.dart` (20) | Marking delivered: wrong cash refused (nothing sent), rubbish input refused, exact cash sent once with an `Idempotency-Key`, paid sends 0, double tap sends one request, timeout then retry reuses the same key and survives a restart, 503/429 retried quietly, 409 already-delivered is success, 409 reassigned kept for the office, server 422 shows the expected amount, wrong phone clock corrected, one stuck delivery does not block the rest, all 60 deliveries loaded in 3 pages. Also money parsing, string amounts, and one unreadable row. |
| `test/delivery_state_test.dart` (8) | Paging (25 at a time, 60 reachable) and search. |
| `test/login_test.dart` (14) | The intro paginator and the **Get started** button, sign-in, sign-out. |

## Build an APK to send to a courier

```bash
flutter build apk --release --dart-define=BASE_URL=http://<server-address>:4000
```

The file is `build/app/outputs/flutter-apk/app-release.apk`.

## If something goes wrong

| Problem | Fix |
|---|---|
| "No signal" or connection refused on the emulator | Is the API running? Use `10.0.2.2`, not `localhost`, inside the emulator. |
| Works on the emulator but not a phone | Use your computer's Wi-Fi address with `--dart-define=BASE_URL=...`, same Wi-Fi, firewall open on 4000. |
| Cleartext HTTP traffic not permitted | The manifest edit for `usesCleartextTraffic` is missing (step 2). |
| **Call** does nothing on the emulator | Emulators often have no dialler. On a phone it opens the dialler; if it cannot, the app shows the number. |
| Everything shows "assigned" again | You restarted the mock; it resets. |
| Analyzer says a class or file is missing | Run `flutter pub get`, then check the file is in the folder listed below. |

## How it is organised

State management is `provider` (`ChangeNotifier`). Three notifiers sit above `MaterialApp` in `main.dart`; screens use `context.watch` / `Consumer` to listen and `context.read` to act.

| File | What it does |
|---|---|
| `lib/main.dart` | Starts the app and provides the three notifiers. |
| `lib/services/money.dart` | Money as whole pence. Reads `40`, `147.5`, `"110.00"`; rejects what it cannot read. |
| `lib/models/delivery.dart` | `Delivery`. One unreadable row throws, and the caller skips just that row. |
| `lib/services/api.dart` | HTTP: follows `next` through all pages, 12 s timeout, `Idempotency-Key`, clear outcomes. |
| `lib/services/outbox.dart` | Deliveries marked delivered but not yet confirmed, saved on the phone (ids and money only). |
| `lib/services/clock.dart` | Learns the phone's clock error from the server's `Date` header. |
| `lib/services/controller.dart` | `CourierController`: data and network. Load, validate cash, double-tap guard, queue, retry. |
| `lib/state/delivery_state.dart` | `DeliveryListState`: search text and how many rows each tab shows. |
| `lib/state/session_state.dart` | `SessionState`: the courier's name, saved on the phone. |
| `lib/screens/login_page.dart` | The intro paginator, ending in **Get started**. |
| `lib/screens/auth_gate.dart` | Shows the intro until a name is saved, then the list. |
| `lib/screens/deliveries.dart` | The list: tabs, search, paging, banners, sign out. |
| `lib/screens/delivery.dart` | One delivery: address, Call, and the Delivered sheet. |

## Other files

- `DECISIONS.md`: what I found with `--real`, what I fixed, what I left out, and questions for Kerbwise.
- `REVIEW.md`: review of Kwesi's pull request. `REPLY.md`: the email to Hannah.

## Honest status

The API behaviour in `DECISIONS.md` was observed by calling the running `--real` server with scripts. The Dart code and tests were written without a Flutter SDK available, so run `flutter test` and a run on a device before relying on them.