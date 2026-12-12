
import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _webUrl =
      'http://localhost/ABSENSI-TK/backend';

  static const String _androidUrl =
      'http://10.0.2.2/ABSENSI-TK/backend';

  static String get baseUrl {
    if (kIsWeb) {
      return _webUrl;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return _androidUrl;
    }

    return _webUrl;
  }

  static String get login =>
      '$baseUrl/api/auth/login.php';
}
