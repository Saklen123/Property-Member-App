String htmlToPlainText(String content) {
  final withoutTags = content
      .replaceAll(
        RegExp(r'<(script|style)\b[^>]*>[\s\S]*?</\1>', caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(
          r'</(p|div|h[1-6]|section|article|blockquote|tr)\s*>',
          caseSensitive: false,
        ),
        '\n',
      )
      .replaceAll(RegExp(r'<hr\b[^>]*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '');

  const namedEntities = {
    'amp': '&',
    'apos': "'",
    'bull': '•',
    'copy': '©',
    'gt': '>',
    'hellip': '…',
    'ldquo': '“',
    'lsquo': '‘',
    'lt': '<',
    'mdash': '—',
    'nbsp': ' ',
    'ndash': '–',
    'quot': '"',
    'rdquo': '”',
    'reg': '®',
    'rsquo': '’',
    'trade': '™',
  };
  final decoded = withoutTags.replaceAllMapped(
    RegExp(r'&(#x[0-9a-f]+|#\d+|[a-z][a-z0-9]+);', caseSensitive: false),
    (match) {
      final entity = match.group(1)!.toLowerCase();
      final namedValue = namedEntities[entity];
      if (namedValue != null) return namedValue;
      if (entity.startsWith('#x')) {
        final codePoint = int.tryParse(entity.substring(2), radix: 16);
        return codePoint == null || codePoint < 0 || codePoint > 0x10ffff
            ? '\uFFFD'
            : String.fromCharCode(codePoint);
      }
      if (entity.startsWith('#')) {
        final codePoint = int.tryParse(entity.substring(1));
        return codePoint == null || codePoint < 0 || codePoint > 0x10ffff
            ? '\uFFFD'
            : String.fromCharCode(codePoint);
      }
      return match[0]!;
    },
  );
  return decoded
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n')
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
