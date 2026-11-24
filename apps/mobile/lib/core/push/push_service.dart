import 'package:flutter/foundation.dart';

/// Source of the device push token (FCM). The real implementation needs the
/// owner's Firebase project (google-services.json); until then the app runs
/// with [LoggingPushService] and shows a development notice (guide 1.6).
abstract class PushService {
  bool get isRealProvider;

  /// Returns the push token, or null when push is not configured.
  Future<String?> obtainToken();
}

class LoggingPushService implements PushService {
  @override
  bool get isRealProvider => false;

  @override
  Future<String?> obtainToken() async {
    debugPrint('[push] Firebase is not configured: running without push.');
    return null;
  }
}
