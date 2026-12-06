# WhatsApp alerts

## What the app does today (sample build)

`lib/services/whatsapp_alert_service.dart` builds everything a backend needs and
the SOS screen shows the result:

- `WhatsAppAlert.message(...)` — the alert text.
- `WhatsAppAlert.chatLink(...)` — `https://wa.me/<number>?text=<encoded>`, a
  fallback that opens WhatsApp from the sender's own phone with the text ready.
- `WhatsAppAlert.cloudApiPayload(...)` — the exact JSON body for
  `POST https://graph.facebook.com/v21.0/{phone_number_id}/messages` using a
  template named `family_sos_alert` in `en`.

Delivery in the demo is simulated. No message leaves the device.

## Why one message per member, not one message to the group

The Cloud API cannot post into an existing consumer group:

- **Groups API** works only with groups the business **creates through the API**,
  joined by invite link, capped at **8 participants**, and it requires an
  **Official Business Account**. A group you already have on your phone cannot be
  attached to the business number, so it stays out of reach — the 8-participant
  cap is not the blocker.
- **One-to-one template messages** reach every member reliably, with delivery
  status per person. That is what this app uses.

If you ever want the API-created group: it is a separate, small, invite-only group
created and owned by the business, and everyone joins by link. It is not the
family's existing group, and messages there still count against template rules.

## Template to submit for approval

Name `family_sos_alert`, category **Utility**, language `en`, body:

```
{{1}} needs help now. Last location: {{2}} ({{3}}). Please call back right away.
```

Three body parameters: the sender's first name, their last known place, and the
time. The payload in `cloudApiPayload()` also carries a URL button parameter so
the button can deep-link to the live location page.

## Suggested backend

1. Cloud Function `onSos` triggered by the SOS document.
2. Load the family's members (E.164 numbers) from Firestore.
3. For each member, `POST /messages` with the template payload.
4. Store each `message_id` and the webhook status (`sent`, `delivered`, `read`,
   `failed`) back on the alert document, so the app can show real ticks.
5. Rate-limit: one alert per member per 60 seconds; log every send.

Keep the system-user token in Secret Manager, never in the app bundle.
