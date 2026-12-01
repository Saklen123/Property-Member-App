String formatAnnouncementDate(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final meridiem = local.hour < 12 ? 'AM' : 'PM';
  return '$day-$month-${local.year}, ${hour.toString().padLeft(2, '0')}:$minute $meridiem';
}

String normalizeAnnouncementCreator(String name) =>
    name.trim().toLowerCase() == 'platform super admin'
        ? 'Super Admin'
        : name.trim();

String announcementDetailText(String html) {
  return html
      .replaceAll(
        RegExp(r'<script\b[^>]*>[\s\S]*?</script>', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(r'<iframe\b[^>]*>[\s\S]*?</iframe>', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false),
        '\n',
      )
      .replaceAll(
        RegExp(r'<\s*li\b[^>]*>', caseSensitive: false),
        '• ',
      )
      .replaceAll(
        RegExp(r'</\s*(p|div|li|h[1-6])\s*>', caseSensitive: false),
        '\n',
      )
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#160;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\n[ \t]*\n[ \t]*\n+'), '\n\n')
      .trim();
}

String announcementFileNameFromUrl(String url) {
  final segments = Uri.tryParse(url)?.pathSegments;
  if (segments == null || segments.isEmpty) return 'Attachment';
  try {
    return Uri.decodeComponent(segments.last);
  } on FormatException {
    return segments.last;
  }
}
