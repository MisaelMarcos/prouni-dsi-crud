import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  // Chaves publicas de cliente Web (pre-configuradas para facilitar a avaliacao academica;
  // podem ser sobrescritas via --dart-define em tempo de build).
  static const String _envApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _envAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _envMessagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String _envProjectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _envAuthDomain =
      String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const String _envStorageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static const String _apiKey = _envApiKey != ''
      ? _envApiKey
      : 'AIzaSyAEBZ3rFV8tw3uAAQquU04Q_lJ2YPeATfs';
  static const String _appId = _envAppId != ''
      ? _envAppId
      : '1:1093164465906:web:92e311ab154b6690c51a6b';
  static const String _messagingSenderId = _envMessagingSenderId != ''
      ? _envMessagingSenderId
      : '1093164465906';
  static const String _projectId =
      _envProjectId != '' ? _envProjectId : 'dsi-prouni';
  static const String _authDomain = _envAuthDomain != ''
      ? _envAuthDomain
      : 'dsi-prouni.firebaseapp.com';
  static const String _storageBucket = _envStorageBucket != ''
      ? _envStorageBucket
      : 'dsi-prouni.firebasestorage.app';

  static bool get isConfigured =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _messagingSenderId.isNotEmpty &&
      _projectId.isNotEmpty;

  static FirebaseOptions get web => FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
        authDomain: _authDomain.isNotEmpty ? _authDomain : null,
        storageBucket: _storageBucket.isNotEmpty ? _storageBucket : null,
      );
}
