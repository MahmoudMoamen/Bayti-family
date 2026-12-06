import 'package:url_launcher/url_launcher.dart';

/// Opens links, phone calls and WhatsApp. Faked in tests.
abstract class LinkLauncher {
  Future<bool> open(Uri uri);

  Future<bool> call(String phone);

  Future<bool> message(String phone);
}

class UrlLinkLauncher implements LinkLauncher {
  const UrlLinkLauncher();

  @override
  Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> call(String phone) => open(Uri.parse('tel:${_digits(phone)}'));

  @override
  Future<bool> message(String phone) =>
      open(Uri.parse('sms:${_digits(phone)}'));

  String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9+]'), '');
}

/// Records what would have been opened, for tests and screenshots.
class RecordingLinkLauncher implements LinkLauncher {
  final List<Uri> opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }

  @override
  Future<bool> call(String phone) => open(Uri.parse('tel:$phone'));

  @override
  Future<bool> message(String phone) => open(Uri.parse('sms:$phone'));
}
