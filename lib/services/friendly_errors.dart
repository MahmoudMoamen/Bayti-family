import '../data/local_backend.dart' show BackendException;

/// Turns whatever a backend or a platform plugin throws into a sentence a
/// person can act on.
///
/// Nothing raw ever reaches the screen. Firebase's own text ("An internal
/// error has occurred. [ API key not valid. Please pass a valid API key. ]")
/// tells a user nothing and reads like the app is broken, when in fact the
/// build simply has no working project behind it.
String friendlyMessage(Object error) {
  if (error is BackendException) {
    return _clean(error.message);
  }
  return _clean(error.toString());
}

/// True when the failure is the build's Firebase setup rather than something
/// the user did. Those are the errors worth falling back to this-device mode for.
bool isConfigurationError(Object error) {
  final text = error.toString().toLowerCase();
  const markers = <String>[
    'api key',
    'api-key',
    'api_key',
    'appid',
    'app id',
    'project id',
    'configuration',
    'internal error has occurred',
    'firebase',
    'permission-denied',
    'failed-precondition',
  ];
  return markers.any(text.contains);
}

String _clean(String raw) {
  final text = raw.replaceFirst('Exception: ', '').replaceFirst('Exception:', '');
  final lower = text.toLowerCase();

  const network = <String>[
    'network',
    'unavailable',
    'offline',
    'timed out',
    'timeout',
    'socket',
  ];
  if (network.any(lower.contains)) {
    return 'No connection right now. Everything is still saved on this phone, '
        'and Bayti will try again when you are back online.';
  }

  const configuration = <String>[
    'api key',
    'api-key',
    'api_key',
    'appid',
    'app id',
    'project id',
    'projectid',
    'configuration',
    'internal error has occurred',
    'firebase',
    'cloud_firestore',
    'firebase_auth',
    'permission-denied',
    'failed-precondition',
  ];
  if (configuration.any(lower.contains)) {
    return 'This build has no working Firebase project, so everything stays on '
        'this phone. Syncing across phones needs Firebase set up first '
        '(docs/SETUP.md).';
  }

  return text;
}
