String formatTimestamp(DateTime dt) {
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}

String sanitizeRoute(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.isEmpty) return '/';
  return trimmed.startsWith('/') ? trimmed : '/$trimmed';
}

String redactSensitiveTokens(String raw) {
  var result = raw;
  result = result.replaceAll(
    RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
    'Bearer [TOKEN_DISAMARKAN]',
  );
  result = result.replaceAll(
    RegExp(r'(AIza[0-9A-Za-z\-_]{10,}|sk-[0-9A-Za-z]{10,})'),
    '[KEY_DISAMARKAN]',
  );
  result = result.replaceAll(
    RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
    '[EMAIL_DISAMARKAN]',
  );
  return result;
}

String cleanErrorMessage(Object error) {
  final cleaned = error.toString().replaceFirst('Exception: ', '');
  return redactSensitiveTokens(cleaned);
}
