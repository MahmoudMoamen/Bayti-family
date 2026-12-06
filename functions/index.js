// Bayti SOS fan-out.
//
// When an alert document is created under families/{familyId}/alerts/{alertId}
// this function sends the approved WhatsApp template to every member of the
// family except the sender, then writes the per-member delivery status back so
// the app can show real ticks.
//
// Deploy:
//   firebase functions:secrets:set WHATSAPP_TOKEN
//   firebase functions:secrets:set WHATSAPP_PHONE_ID
//   firebase deploy --only functions
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { defineSecret } = require('firebase-functions/params');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');

initializeApp();
const db = getFirestore();

const WHATSAPP_TOKEN = defineSecret('WHATSAPP_TOKEN');
const WHATSAPP_PHONE_ID = defineSecret('WHATSAPP_PHONE_ID');

const TEMPLATE_NAME = 'family_sos_alert';
const TEMPLATE_LANGUAGE = 'en';
const GRAPH_VERSION = 'v21.0';

function timeLabel(date) {
  return date.toLocaleTimeString('en-GB', {
    hour: '2-digit',
    minute: '2-digit',
    timeZone: 'Africa/Cairo',
  });
}

async function sendTemplate({ to, fromName, place, time }) {
  const url =
    `https://graph.facebook.com/${GRAPH_VERSION}/` +
    `${WHATSAPP_PHONE_ID.value()}/messages`;
  const response = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${WHATSAPP_TOKEN.value()}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      messaging_product: 'whatsapp',
      recipient_type: 'individual',
      to: to.replace(/[^0-9]/g, ''),
      type: 'template',
      template: {
        name: TEMPLATE_NAME,
        language: { code: TEMPLATE_LANGUAGE },
        components: [
          {
            type: 'body',
            parameters: [
              { type: 'text', text: fromName },
              { type: 'text', text: place },
              { type: 'text', text: time },
            ],
          },
        ],
      },
    }),
  });
  if (!response.ok) {
    throw new Error(`WhatsApp ${response.status}: ${await response.text()}`);
  }
  return response.json();
}

exports.sendSosAlerts = onDocumentCreated(
  {
    document: 'families/{familyId}/alerts/{alertId}',
    secrets: [WHATSAPP_TOKEN, WHATSAPP_PHONE_ID],
    region: 'europe-west1',
  },
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;
    const alert = snapshot.data();
    const { familyId } = event.params;

    const members = await db
      .collection('families')
      .doc(familyId)
      .collection('members')
      .get();

    const createdAt = alert.createdAt?.toDate?.() ?? new Date();
    const time = timeLabel(createdAt);
    const deliveries = { ...(alert.deliveries || {}) };

    await Promise.all(
      members.docs
        .filter((doc) => doc.id !== alert.fromUid)
        .map(async (doc) => {
          const member = doc.data();
          const phone = (member.phone || '').replace(/[^0-9]/g, '');
          if (!phone) {
            deliveries[doc.id] = {
              memberName: member.name || '',
              phone: '',
              status: 'failed',
              detail: 'No phone number saved',
            };
            return;
          }
          try {
            const result = await sendTemplate({
              to: phone,
              fromName: alert.fromName || 'A family member',
              place: alert.placeName || 'location unavailable',
              time,
            });
            deliveries[doc.id] = {
              memberName: member.name || '',
              phone,
              status: 'delivered',
              detail: result?.messages?.[0]?.id || 'sent',
            };
          } catch (error) {
            deliveries[doc.id] = {
              memberName: member.name || '',
              phone,
              status: 'failed',
              detail: String(error).slice(0, 200),
            };
          }
        }),
    );

    await snapshot.ref.set(
      { deliveries, fanOutAt: FieldValue.serverTimestamp() },
      { merge: true },
    );
  },
);
