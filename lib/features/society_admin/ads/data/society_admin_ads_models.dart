class SocietyAdminAdBanner {
  const SocietyAdminAdBanner({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.linkUrl,
    required this.expiresAt,
    required this.status,
    required this.section,
    required this.showInPopup,
    required this.popupOrder,
    required this.createdByName,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String imageUrl;
  final String linkUrl;
  final DateTime? expiresAt;
  final String status;
  final String section;
  final bool showInPopup;
  final int popupOrder;
  final String createdByName;
  final DateTime createdAt;

  factory SocietyAdminAdBanner.fromJson(Object? value) {
    final json = _object(value, 'ad banner');
    return SocietyAdminAdBanner(
      id: _string(json, 'id', 'ad banner'),
      title: _string(json, 'title', 'ad banner'),
      imageUrl: _string(json, 'imageUrl', 'ad banner'),
      linkUrl: _string(json, 'linkUrl', 'ad banner'),
      expiresAt: _optionalDate(json, 'expiresAt', 'ad banner'),
      status: _string(json, 'status', 'ad banner'),
      section: _string(json, 'section', 'ad banner'),
      showInPopup: _bool(json, 'showInPopup', 'ad banner'),
      popupOrder: _integer(json, 'popupOrder', 'ad banner'),
      createdByName: _string(json, 'createdByName', 'ad banner'),
      createdAt: _date(json, 'createdAt', 'ad banner'),
    );
  }
}

class SocietyAdminAdsData {
  const SocietyAdminAdsData({
    required this.admin,
    required this.member,
    required this.popup,
  });

  final List<SocietyAdminAdBanner> admin;
  final List<SocietyAdminAdBanner> member;
  final List<SocietyAdminAdBanner> popup;
}

Map<String, dynamic> _object(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _string(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Invalid "$key" in $context; expected a string.');
}

bool _bool(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

int _integer(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

DateTime _date(Map<String, dynamic> json, String key, String context) {
  final value = DateTime.tryParse(_string(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}

DateTime? _optionalDate(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException(
        'Invalid "$key" in $context; expected a date or null.');
  }
  final date = DateTime.tryParse(value);
  if (date == null) throw FormatException('Invalid "$key" in $context.');
  return date;
}
