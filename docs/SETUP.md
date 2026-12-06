# Setting up the shared backend (Firebase)

This is the part that lets two phones see each other. You only do it once, and
the app keeps working on one phone until you do.

**Until you finish this, the app runs on this phone only, and that is a
supported way to use it.** It does not try Firebase in the background and it
never shows a Firebase error. The placeholders in `lib/data/firebase_config.dart`
start with `PASTE_ME_` and are treated as "no project here"; a value that is
half filled or not shaped like a real key is treated the same way.

Time: about 15 minutes. You need a Google account.

## 1. Make a Firebase project

1. Go to <https://console.firebase.google.com> and press **Add project**.
2. Name it `bayti` (any name works), turn Google Analytics off, press **Create**.
3. In the left sidebar press **Build → Authentication → Get started**.
4. Under **Sign-in method** choose **Phone**, switch it on, and press **Save**.
5. While you are there, open the **Settings** tab of Phone sign-in and add a
   **test phone number** (for example `+201140014510` with code `123456`). That
   lets you sign in while your real number is not verified yet.

## 2. Make the database

1. Sidebar: **Build → Firestore Database → Create database**.
2. Choose **Production mode** (rules come next), pick the region closest to you,
   press **Create**.
3. Open the **Rules** tab, replace everything with this, and press **Publish**:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow read, write: if request.auth.uid == uid;
    }
    match /inviteCodes/{code} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
    }
    match /families/{familyId} {
      function member() {
        return request.auth.uid in
          get(/databases/$(database)/documents/families/$(familyId)/members).data.keys();
      }
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update: if request.auth != null;
      match /members/{uid} {
        allow read, write: if request.auth != null;
      }
      match /activity/{eventId} {
        allow read, create: if request.auth != null;
      }
      match /alerts/{alertId} {
        allow read, create, update: if request.auth != null;
      }
    }
  }
}
```

If the `member()` helper gives you trouble, the simpler version below is fine
for a family app: `allow read, write: if request.auth != null;` on
`families/{familyId}` and everything under it.

## 3. Add the app to the project

1. In **Project settings** (gear icon) scroll to **Your apps** and press the
   **Android** icon.
2. Android package name: `com.bayti.bayti_family`. Press **Register app**.
3. Download `google-services.json` and put it in `android/app/`.
4. Press **Next** through the remaining screens (the Gradle steps are already
   done in this project).
5. Press the **iOS** icon, bundle ID `com.bayti.baytiFamily`, download
   `GoogleService-Info.plist` and put it in `ios/Runner/`.
6. Back on **Project settings**, scroll to **Your apps → SDK setup and
   configuration → Config** and copy the values you see there.

## 4. Give the app the keys

Either paste them into `lib/data/firebase_config.dart`, or keep them out of the
repo and pass a file at build time:

```json
{
  "FIREBASE_API_KEY": "AIza...",
  "FIREBASE_APP_ID": "1:1234567890:android:abc123",
  "FIREBASE_MESSAGING_SENDER_ID": "1234567890",
  "FIREBASE_PROJECT_ID": "bayti",
  "FIREBASE_STORAGE_BUCKET": "bayti.appspot.com"
}
```

```bash
flutter run --dart-define-from-file=firebase.env.json
```

Build the release APK the same way:

```bash
flutter build apk --release --dart-define-from-file=firebase.env.json
```

Settings → Backend should now say **Firebase · shared**. Sign in on a second
phone with its own number, then in Family press **Invite** and give them the
code.

## 5. Optional: WhatsApp alerts from the backend

The app already reaches every family phone through Firestore, and it opens
WhatsApp on the sender's phone. If you also want the backend to send the
messages by itself (no taps), deploy the Cloud Function in `functions/`:

```bash
cd functions
npm install
firebase functions:secrets:set WHATSAPP_TOKEN   # paste your Cloud API token
firebase functions:secrets:set WHATSAPP_PHONE_ID
firebase deploy --only functions
```

The template text to submit for approval is in
[`WHATSAPP.md`](WHATSAPP.md). Until then, leave Settings → WhatsApp handoff on.

## Common questions

**Do I have to do this?** No. Without the keys the app is fully usable on one
phone: sign up, create a family, real GPS, geofence, SOS.

**How much does Firebase cost?** The free Spark plan covers phone sign-in and a
family-sized Firestore database. You only need Blaze if you deploy the Cloud
Function.

**Why does sign-in fail with "app not authorized"?** Android needs your SHA-1 in
Firebase: `cd android && ./gradlew signingReport`, then paste the SHA-1 into
**Project settings → Your apps → Add fingerprint**.

**Where do I change the home location?** Settings → Home → **Set home to where I
am**, standing at home. The radius slider decides how big "home" is.
