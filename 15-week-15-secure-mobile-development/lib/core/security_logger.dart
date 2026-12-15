import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import 'format.dart';

void logSecurityEvent(String event) {
  if (kDebugMode) {
    developer.log(redactSensitiveTokens(event), name: 'app.security');
  }
}
