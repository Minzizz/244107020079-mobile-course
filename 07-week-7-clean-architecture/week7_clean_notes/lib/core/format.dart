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

String cleanErrorMessage(Object error) {
  return error.toString().replaceFirst('Exception: ', '');
}
