String? safeSessionNamespace(String? raw) {
  final value = raw?.trim();
  if (value == null || value.isEmpty) return null;

  final sanitized = value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9._-]+'), '_')
      .replaceAll(RegExp(r'^[._-]+|[._-]+$'), '');

  if (sanitized.isEmpty) return null;
  return sanitized.length > 64 ? sanitized.substring(0, 64) : sanitized;
}
