# Bayti — family location app

A real Flutter app for one household: everyone signs in with their phone number,
joins the family with an invite code, and the family sees each other on a live
map. Home and away come from the phone's GPS and a geofence around your home,
and the SOS button writes a real alert that every other phone in the family sees
straight away.

| Sign in | Map | Family |
|---|---|---|
| ![sign in](screenshots/01_onboarding_phone.png) | ![map](screenshots/05_map.png) | ![family](screenshots/06_family.png) |

| Member | Activity | SOS |
|---|---|---|
| ![member](screenshots/07_member_detail.png) | ![activity](screenshots/08_activity.png) | ![sos](screenshots/11_sos_sent.png) |

## What actually works

- **Sign-up that survives a restart.** Phone sign-in, 6-digit code, your name and
  avatar colour are stored in the backend and restored on launch.
- **Create a family or join one with a code.** Codes look like `BAYTI-7K2M`.
- **Live device location.** Real GPS through `geolocator`, with the runtime
  permission flow, written to the family every N seconds (you choose N).
- **Home / away from a geofence you set.** "Set home to where I am" plus a
  radius slider. Inside the radius is *at home*, outside is *out*, above 6 km/h
  is *moving*, and a fix older than 10 minutes is *offline*. Arrivals and
  departures are written to the family feed.
- **SOS that really sends.** A 5-second cancellable countdown, then an alert
  document is written to the family backend (so every other phone shows it and
  can call), and WhatsApp opens with the message ready for each member.
- **Settings that change behaviour.** Share location on/off (pauses the GPS and
  tells the family), update frequency, low-battery threshold, WhatsApp handoff,
  home radius, family name, your name and colour.
- **Two backends, one codebase.** Firebase (phone auth + Firestore) when it is
  configured, local storage on a single phone when it is not. Nothing in the UI
  knows the difference. Setup: [`docs/SETUP.md`](docs/SETUP.md).

## Run it

```bash
flutter --version      # built and tested on Flutter 3.50.2 / Dart 3.14
flutter pub get
flutter run            # a phone, or: flutter run -d chrome
```

With no Firebase keys the app runs **on this phone**: sign in with any number,
any 6-digit code, and the whole journey works, family, map, home and away,
activity and SOS, all stored on the device. Add the keys from
[`docs/SETUP.md`](docs/SETUP.md) and the same build shares data between phones.

> **Placeholders are never used.** `lib/data/firebase_config.dart` ships with
> values that start with `PASTE_ME_`. A build that still contains them is
> treated as having no Firebase at all: it never starts Firebase and never shows
> a Firebase error. `grep -rn PASTE_ME lib/` should only ever match that file.
> A half filled or malformed config is rejected the same way, so "API key not
> valid" cannot reach a user.

```bash
flutter analyze                        # clean
flutter test                           # unit + widget tests
flutter test test/screenshots_test.dart  # regenerates ./screenshots
```

## App icon

The launcher icon is the same house mark as the in-app brand: deep green tile,
cream roof and walls, one amber light in the doorway.

- Master: `assets/icon/app_icon_1024.png` (also `app_icon_foreground_1024.png`
  and `app_icon_monochrome_1024.png` for Android's adaptive icon).
- Android: every `mipmap-*` density, plus `mipmap-anydpi-v26/ic_launcher.xml`
  (adaptive icon with background, foreground and monochrome layers).
- iOS: the full `AppIcon.appiconset` (20pt to 1024pt).
- Web: `web/icons` and `web/favicon.png`.

## Layout

```
lib/
  main.dart, app.dart, bootstrap.dart   # entry point, router, dependency wiring
  data/                                 # backend interface + Firebase + local
  models/                               # Family, FamilyMember, ActivityEvent, SosAlert
  services/                             # GPS, geofence maths, settings, WhatsApp, links
  state/app_controller.dart             # session, family stream, location, SOS
  screens/                              # onboarding, map, family, activity, settings, sos
  widgets/                              # map, pins, rows, buttons, brand mark
functions/                              # Cloud Function that sends the WhatsApp templates
docs/SETUP.md                           # backend setup for a non-expert
docs/BACKEND.md                         # data model, security rules, location details
docs/WHATSAPP.md                        # why one message per member, template text
```

Map tiles © OpenStreetMap contributors.
