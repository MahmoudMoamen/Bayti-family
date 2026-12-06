# WhatsApp alerts

Bayti does not send SMS and does not pretend to. It uses WhatsApp, which every
phone in Egypt already has, and it does it in a way that works without an
expensive business account.

## Two layers

**1. The handoff, on the sender's phone.** When the SOS countdown finishes the
app opens WhatsApp with a prepared message. One tap sends it. This works with a
personal WhatsApp account, needs no server, and is what happens today when you
run the app in local mode or without the Cloud Function deployed.

**2. The server fan-out, optional.** With the Cloud Function in `functions/`
deployed and WhatsApp Cloud API credentials set, the alert is also sent from the
server to every family member as an approved template message, so the sender
does not have to message each person one by one.

## One message per member, not a group

It would be simpler to create a WhatsApp group and drop one message in it. Bayti
does not, for three reasons:

1. A group message is one notification for the whole family. If someone has the
   group muted, they miss the alert. A direct message is a direct notification.
2. The app knows which members were actually reached only if it sends
   individually. The `deliveries` map on the alert document records per member
   status, so the sender sees who got it.
3. Groups require everyone to be added by a person. A family that joins later
   would need to be re-added by hand. Per-member sends follow the member list in
   Firestore automatically.

## The template

The Cloud Function sends one approved template, `family_sos_alert`, category
Utility, language `en`. Body:

```
{{1}} needs help. Last known location: {{2}}, at {{3}}.
```

- `{{1}}` the sender's name
- `{{2}}` the place label, for example "Home, Dokki" or "30.03, 31.21"
- `{{3}}` the time, 24 hour, Cairo time

Create it in WhatsApp Manager, then wait for approval (usually minutes). Utility
templates for a genuine alert are normally approved; avoid marketing language
and avoid words that read like advertising.

## Credentials

Two secrets, never in the repository:

```bash
firebase functions:secrets:set WHATSAPP_TOKEN
firebase functions:secrets:set WHATSAPP_PHONE_ID
```

`WHATSAPP_TOKEN` is a permanent System User token from Meta Business Settings
with `whatsapp_business_messaging` permission. `WHATSAPP_PHONE_ID` is the phone
number ID shown at the top of the WhatsApp API setup page, not the phone number
itself.

## Rules that matter

- The recipient must have messaged your business number at least once, or be in
  an approved template flow. For a family app, the honest setup is: each member
  sends "hi" to the Bayti number once when they join. `docs/SETUP.md` says so.
- A template message costs a small amount per conversation in most countries.
  Check current Meta pricing before promising a free service.
- If the token or phone ID is missing, the function records `failed` for each
  member with the reason, and the app still shows the handoff path. Nothing
  silently disappears.

## What the app shows

The SOS screen after sending lists each member with a status: sent, delivered,
failed, or "needs WhatsApp opened" for the handoff path. The data comes from the
`deliveries` map the function writes back onto the alert document.
