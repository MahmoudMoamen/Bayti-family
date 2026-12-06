import 'dart:convert';

/// Everything the app needs to reach the family on WhatsApp.
///
/// The in-app path is real: the alert document is written to Firestore and the
/// other phones show it immediately. WhatsApp itself is reached either by
/// opening WhatsApp with the message ready (`chatLink`, what the app does) or
/// by the Cloud Function in `functions/`, which sends the approved template to
/// every member through the WhatsApp Cloud API.
class WhatsAppAlert {
  const WhatsAppAlert._();

  static const String templateName = 'family_sos_alert';
  static const String templateLanguage = 'en';

  /// Human-readable alert, also used for the `wa.me` link.
  static String message({
    required String fromName,
    required String place,
    required String timeLabel,
  }) {
    return 'SOS from $fromName - needs help now.\n'
        'Last location: $place ($timeLabel).\n'
        'Please call back right away.';
  }

  /// Opens WhatsApp with the text ready, from the sender's own number.
  static Uri chatLink({required String phone, required String text}) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return Uri.parse('https://wa.me/$digits?text=${Uri.encodeComponent(text)}');
  }

  /// The exact request body for POST /v1/{phone_number_id}/messages.
  static Map<String, dynamic> cloudApiPayload({
    required String toPhone,
    required String fromName,
    required String place,
    required String timeLabel,
  }) {
    return <String, dynamic>{
      'messaging_product': 'whatsapp',
      'recipient_type': 'individual',
      'to': toPhone.replaceAll(RegExp(r'[^0-9]'), ''),
      'type': 'template',
      'template': <String, dynamic>{
        'name': templateName,
        'language': <String, dynamic>{'code': templateLanguage},
        'components': <Map<String, dynamic>>[
          <String, dynamic>{
            'type': 'body',
            'parameters': <Map<String, String>>[
              {'type': 'text', 'text': fromName},
              {'type': 'text', 'text': place},
              {'type': 'text', 'text': timeLabel},
            ],
          },
          <String, dynamic>{
            'type': 'button',
            'sub_type': 'url',
            'index': '0',
            'parameters': <Map<String, String>>[
              {'type': 'text', 'text': 'live-location'},
            ],
          },
        ],
      },
    };
  }

  static String payloadPreview({
    required String toPhone,
    required String fromName,
    required String place,
    required String timeLabel,
  }) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(cloudApiPayload(
      toPhone: toPhone,
      fromName: fromName,
      place: place,
      timeLabel: timeLabel,
    ));
  }
}
