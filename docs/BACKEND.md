# Backend

Bayti runs in two modes. The app picks one at start-up in `lib/bootstrap.dart`:

- **Firebase mode** when `lib/data/firebase_config.dart` has real values (see
  [SETUP.md](SETUP.md)). Phone numbers are verified by Firebase Auth, and every
  family lives in Firestore, so two phones see the same family.
- **Local mode** when the config still holds the `PASTE_ME` placeholders. The
  same screens run against `LocalBackend`, which keeps state on the device
  (`shared_preferences`). One phone, no network, no account server. Nothing in
  the UI is faked: local mode really does create a family, store members and
  record alerts, it just cannot leave the phone.

Both backends implement `BaytiBackend` (`lib/data/backend.dart`), so no screen
knows which one is running. A small note appears in Settings and on the family
screen when the app is in local mode, so you are never guessing.

## Firestore data model

```
users/{uid}
  phone: string            // E.164, verified by Firebase Auth
  name: string
  photo: string            // initials key or emoji avatar key
  createdAt: timestamp

inviteCodes/{CODE}         // CODE is 6 characters, uppercase
  familyId: string
  createdBy: string        // uid
  createdAt: timestamp

families/{familyId}
  name: string
  ownerUid: string
  inviteCode: string
  homeLabel: string
  homeLat: number
  homeLng: number
  radiusMeters: number
  createdAt: timestamp

families/{familyId}/members/{uid}
  uid: string
  name: string
  phone: string
  photo: string
  role: string             // 'owner' | 'member'
  isHome: boolean          // derived from the last fix against the geofence
  lat: number
  lng: number
  accuracyMeters: number
  updatedAt: timestamp
  joinedAt: timestamp

families/{familyId}/activity/{eventId}
  uid: string
  name: string
  type: string             // 'arrived' | 'left' | 'joined' | 'sos' | 'location'
  placeName: string
  createdAt: timestamp

families/{familyId}/alerts/{alertId}
  fromUid: string
  fromName: string
  lat: number
  lng: number
  placeName: string
  message: string
  createdAt: timestamp
  deliveries: map          // filled by the Cloud Function, keyed by uid
```

## Who can read what

Rules live in `firestore.rules`. In short:

- A signed-in user can read and write their own `users/{uid}` document.
- Anyone signed in can read `inviteCodes/{CODE}` (that is how joining works) but
  only the family owner can create or delete one.
- A family document and its subcollections are readable and writable only by
  users who have a member document under that family. Membership is checked by
  `exists()` on `families/{familyId}/members/$(request.auth.uid)`.

## Location and the home/away state

`LocationService` (`lib/services/location_service.dart`) wraps `geolocator`. The
app asks for permission when the map screen opens, then subscribes to a
position stream with `LocationAccuracy.high` and a 15 m distance filter. Every
fix goes through `AppController._handleFix`:

1. If the fix is older than 10 minutes (`kStaleFixAfter`), it is ignored.
2. Distance from home is computed with `distanceMeters` in
   `lib/services/geofence.dart`. Inside `radiusMeters` means home.
3. A state change (home to away, or away to home) is written to
   `members/{uid}.isHome` and appended to `activity`.
4. Moving faster than 6 km/h updates the live pin without logging an event, so
   the activity feed stays readable.

The geofence is set by the user: Settings, then "Home location", which takes the
current fix or a typed label plus coordinates.

## SOS

The red button on the map opens a 5 second countdown (`SosScreen`). When it
finishes, `AppController.sendSos`:

1. Writes `alerts/{alertId}` with the current fix and place name.
2. Marks the sender's member document as in an alert.
3. Opens WhatsApp with the alert text addressed to each family member in turn.
   See [WHATSAPP.md](WHATSAPP.md).
4. If the Cloud Function is deployed, the alert also goes out from the server to
   every member without the sender having to touch their phone.

## Cloud Functions

`functions/index.js` has one function, `sendSosAlerts`, triggered on
`families/{familyId}/alerts/{alertId}` creation. It reads the family members,
sends the approved WhatsApp template to each of them, and writes the per-member
result back into `deliveries` so the app can show what actually went out.
Deploy instructions are in [SETUP.md](SETUP.md), step 5.

## Running the tests

```bash
flutter analyze
flutter test
```

`test/app_test.dart` drives the whole journey against a fake backend: sign up,
create a family, add a member, move inside and outside the geofence, fire an
SOS, change a setting. `test/screenshots_test.dart` renders every screen at
iPhone size and writes the PNGs in `screenshots/`.
