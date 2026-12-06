# Bayti — family location app (Flutter)

A calm, Life360-style family app for one household: everyone joins with their phone
number, the family sees everyone on one map, the app shows who is home and who is
out, and an SOS button alerts the whole family on WhatsApp.

This is a **complete, runnable Flutter app with sample data**. Open it, press run,
and every screen works. The backend (phone auth, live location, real WhatsApp
sending) is documented in [`docs/BACKEND.md`](docs/BACKEND.md) and
[`docs/WHATSAPP.md`](docs/WHATSAPP.md) as the next step.

| Onboarding | Map | Family |
|---|---|---|
| ![onboarding](screenshots/01_onboarding_phone.png) | ![map](screenshots/03_map.png) | ![family](screenshots/04_family.png) |

| Member detail | SOS sent | Activity |
|---|---|---|
| ![detail](screenshots/05_member_detail.png) | ![sos](screenshots/07_sos_sent.png) | ![activity](screenshots/08_activity.png) |

## Run it

```bash
flutter --version      # built and tested on Flutter 3.50.2 / Dart 3.14
flutter pub get
flutter run            # pick a device, or: flutter run -d chrome
```

No API keys, no Firebase project, no accounts. Any phone number works and the
demo code is `123456` (there is a "Use demo code" button on the code screen).

Regenerate the screenshots:

```bash
flutter test test/screenshots_test.dart   # writes ./screenshots/*.png
flutter test                              # widget tests
```

## What is in the app

| Screen | What it does |
|---|---|
| Phone sign-in | Country code +20, phone field, "Send code" |
| Code | Six-box OTP entry, resend timer, demo-code shortcut |
| Profile | Name + avatar colour |
| Family setup | Create a family or join with an invite code |
| Map | Live map of the family, home geofence, home marker with member count, pins for everyone who is out, filter chips (Everyone / At home / Out), member cards, floating SOS |
| Family | Everyone split into "At home" and "Out", battery, last update, invite row |
| Member detail | Zoomed map, status, Chat/Call/Route, battery, speed, last update, recent places |
| Activity | Timeline of arrivals, departures, low battery |
| Settings | Family + invite code, WhatsApp alert toggle, sharing toggle, sign out |
| SOS | Hold-to-confirm countdown, per-member delivery list, WhatsApp message preview, "I'm safe" |

## Design

- Material 3, one warm paper background (`#F7F5F0`), one deep green primary
  (`#1F6F5C`), and red only for emergencies.
- Inter (bundled, no network fonts) with tight tracking on headlines.
- Hand-tuned components: `MemberAvatar`, `StatusPill`, `MemberPin`, `SosButton`,
  `PrimaryButton`, `SoftButton`, `ChipPill`.
- The map is a muted OpenStreetMap render of central Cairo, bundled as one
  `assets/images/map_cairo.jpg` with its geographic window in
  `MapWindow` (`lib/widgets/family_map.dart`), so pins land on their real
  neighbourhoods and the app works offline. Map data © OpenStreetMap contributors.
- Sample family: home in Maadi, Dad at the office downtown, Omar at university in
  Giza. Times are pinned to a fixed "now" so labels stay stable.

## Project layout

```
lib/
  main.dart, app.dart          # entry point, AppScope + router
  theme/                       # colours, type scale, ThemeData
  models/                      # FamilyMember, Family, ActivityEvent
  data/sample_data.dart        # the demo family
  state/app_state.dart         # onboarding, tabs, filters, SOS state machine
  services/whatsapp_alert_service.dart   # Cloud API payload + wa.me link
  widgets/                     # avatar, pills, buttons, map, SOS button, rows
  screens/
    onboarding/                # phone, code, profile, family setup
    shell/                     # bottom navigation
    map/, family/, activity/, settings/, sos/
docs/BACKEND.md                # Firebase Auth + Firestore + background location
docs/WHATSAPP.md               # how alerts are sent, and the group limits
test/                          # widget tests + screenshot harness
```

State lives in one `ChangeNotifier` (`AppState`) behind an `InheritedNotifier`
(`AppScope`), so swapping in Firestore later means replacing the data source, not
the screens.

## WhatsApp alerts — read this before promising a group

The SOS flow sends **one WhatsApp message per family member**. That is the only
reliable way to reach an existing family group:

- The WhatsApp Cloud API can message people one-to-one, and it can send
  **template** messages once they are approved.
- The Groups API only works with groups **the business creates itself**
  (invite-link join). It cannot add your number to a group you already have, and
  it cannot post into an existing consumer group — even one with fewer than the
  8-participant cap. It also requires an Official Business Account.
- So: existing family group = not reachable through the API. One-to-one
  templates are the primary path; the API-created group is the documented
  secondary option with those limits. See [`docs/WHATSAPP.md`](docs/WHATSAPP.md).

In this sample build delivery is **simulated** — the SOS screen says so. Wire the
Cloud API (or the `wa.me` fallback link) to send for real.

## What you need for a real build

1. A Firebase project (Blaze plan for Cloud Functions) and the FlutterFire CLI.
2. Phone sign-in enabled, with a test number while the app is unverified.
3. A Google Maps or Mapbox key if you want a live map instead of the bundled one.
4. A WhatsApp Business account, a phone number, an approved template, and a
   small backend that holds the token (never in the app).
5. iOS: `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`,
   background modes `location` + `fetch`; Android: `ACCESS_BACKGROUND_LOCATION`
   plus a foreground service — all detailed in `docs/BACKEND.md`.

## Status

Sample-data build, tested on Flutter 3.50.2. `flutter analyze` is clean and the
widget tests pass. Not wired to a backend yet; not published to any store.
