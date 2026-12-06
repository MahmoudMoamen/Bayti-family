# Backend wiring

The app is built so this is additive: `AppState` is the only data source the
screens read, so a Firestore-backed implementation replaces `sample_data.dart`
without touching the UI.

## 1. Auth — phone number

```dart
await FirebaseAuth.instance.verifyPhoneNumber(
  phoneNumber: '+20$digits',
  verificationCompleted: (credential) => signIn(credential),
  verificationFailed: (e) => showError(e),
  codeSent: (verificationId, _) => pushOtpScreen(verificationId),
  codeAutoRetrievalTimeout: (_) {},
);
```

Then `signInWithCredential(PhoneAuthProvider.credential(verificationId, code))`.
Replace `OtpScreen._verify` and `PhoneScreen._continue` with these calls. On iOS
add the APNs key and `FirebaseAppDelegateProxyEnabled` per the FlutterFire docs;
on Android add your SHA-1/SHA-256 to the Firebase app.

## 2. Firestore shape

```
families/{familyId}
  name: "Moamen family"
  inviteCode: "BAYTI-7K2M"
  home: GeoPoint(29.9602, 31.2569)
  homeRadiusMeters: 1200
  members: [uid, ...]

families/{familyId}/members/{uid}
  name, phone, relation, colorHex, role
  location: GeoPoint          # last fix
  placeName: "Home · Maadi"
  status: "home" | "away" | "moving" | "offline"
  battery: 82
  speedKmh: 0
  updatedAt: Timestamp

families/{familyId}/alerts/{alertId}
  fromUid, fromName, place, createdAt
  deliveries: { uid: {status, messageId, updatedAt} }
```

Rules (sketch):

```
match /families/{familyId} {
  allow read: if request.auth.uid in resource.data.members;
  allow write: if request.auth.uid in resource.data.members;
  match /members/{uid} {
    allow read: if request.auth.uid in get(/databases/$(database)/documents/families/$(familyId)).data.members;
    allow write: if request.auth.uid == uid;
  }
  match /alerts/{alertId} {
    allow create: if request.auth.uid in get(/databases/$(database)/documents/families/$(familyId)).data.members;
    allow read: if request.auth.uid in get(/databases/$(database)/documents/families/$(familyId)).data.members;
  }
}
```

Use `geoflutterfire`-style geohash queries or just read the family's member docs —
a household is small, so one listener per family is fine.

## 3. Location updates

Client side, a foreground service (Android) / `CLLocationManager` (iOS) that writes
`location` + `battery` + `updatedAt` every 30–60 s, and on significant movement.
Recommended package: `geolocator` + `flutter_background_service`, or
`background_locator_2`.

Android `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
```

Ask for foreground location first, then background in a second prompt (Android 11+
requires it to be a separate request, and Play Store review requires a recorded
justification video).

iOS `Info.plist`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Bayti shows your family where you are.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Bayti keeps the family map up to date while the app is closed.</string>
<key>UIBackgroundModes</key>
<array><string>location</string><string>fetch</string></array>
```

## 4. Home / away detection

On each fix, compute the distance to `families/{familyId}.home`; inside
`homeRadiusMeters` → `home`, outside → `away`, moving > 5 km/h → `moving`.
Better: a Cloud Function that runs the transition and writes an `activity` doc, so
the feed does not depend on which phone is open.

## 5. SOS fan-out

`onCreate` of `families/{familyId}/alerts/{alertId}` → send the WhatsApp template
to every member except the sender, write `deliveries`, and write one `activity`
row. See `docs/WHATSAPP.md`.

## 6. Swapping in a live map

`lib/widgets/family_map.dart` draws a bundled image and projects lat/lon with
`MapWindow.project`. To use a real map, keep the same pin widgets and replace the
image + projection:

```dart
FlutterMap(
  options: MapOptions(initialCenter: LatLng(30.02, 31.24), initialZoom: 13),
  children: [
    TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
    MarkerLayer(markers: [
      for (final m in family.members)
        Marker(point: LatLng(m.lat, m.lon), child: MemberPin(member: m)),
    ]),
  ],
)
```

`google_maps_flutter` works too, but needs a key per platform and does not render
in widget tests.
