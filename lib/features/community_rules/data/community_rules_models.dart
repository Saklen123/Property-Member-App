import 'dart:typed_data';

class CommunityRulesAcknowledgment {
  const CommunityRulesAcknowledgment({required this.acknowledgedAt});

  final DateTime? acknowledgedAt;

  bool get isAcknowledged => acknowledgedAt != null;

  factory CommunityRulesAcknowledgment.fromJson(Object? value) {
    final json = _object(value, 'acknowledgment');
    return CommunityRulesAcknowledgment(
      acknowledgedAt: _optionalDate(json, 'acknowledgedAt', 'acknowledgment'),
    );
  }
}

class CommunityRule {
  const CommunityRule({
    required this.id,
    required this.title,
    required this.description,
    required this.documentUrl,
    required this.fineAmount,
    required this.acceptedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String? description;
  final String? documentUrl;
  final int? fineAmount;
  final DateTime? acceptedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CommunityRule.fromJson(Object? value) {
    final json = _object(value, 'community rule');
    return CommunityRule(
      id: _string(json, 'id', 'community rule'),
      title: _string(json, 'title', 'community rule'),
      description: _optionalString(json, 'description', 'community rule'),
      documentUrl: _optionalString(json, 'documentUrl', 'community rule'),
      fineAmount: _optionalInt(json, 'fineAmount', 'community rule'),
      acceptedAt: _optionalDate(json, 'acceptedAt', 'community rule'),
      createdAt: _optionalDate(json, 'createdAt', 'community rule'),
      updatedAt: _optionalDate(json, 'updatedAt', 'community rule'),
    );
  }
}

class CommunityViolationObjection {
  const CommunityViolationObjection({
    required this.text,
    required this.evidenceUrls,
    required this.submittedAt,
  });

  final String text;
  final List<String> evidenceUrls;
  final DateTime submittedAt;

  factory CommunityViolationObjection.fromJson(Object? value) {
    final json = _object(value, 'violation objection');
    return CommunityViolationObjection(
      text: _string(json, 'text', 'violation objection'),
      evidenceUrls: _stringList(json, 'evidenceUrls', 'violation objection'),
      submittedAt: _date(json, 'submittedAt', 'violation objection'),
    );
  }
}

class CommunityViolation {
  const CommunityViolation({
    required this.id,
    required this.ruleTitle,
    required this.description,
    required this.evidenceUrls,
    required this.fineAmount,
    required this.dueDate,
    required this.status,
    required this.outcome,
    required this.resolutionNote,
    required this.createdAt,
    required this.objection,
  });

  final String id;
  final String ruleTitle;
  final String description;
  final List<String> evidenceUrls;
  final int? fineAmount;
  final DateTime? dueDate;
  final String status;
  final String? outcome;
  final String? resolutionNote;
  final DateTime createdAt;
  final CommunityViolationObjection? objection;

  factory CommunityViolation.fromJson(Object? value) {
    final json = _object(value, 'community violation');
    final status = _string(json, 'status', 'community violation');
    if (!const {'OPEN', 'DISPUTED', 'CLOSED'}.contains(status)) {
      throw FormatException('Unknown community violation status: $status');
    }
    final rawObjection = json['objection'];
    if (rawObjection != null && rawObjection is! Map<String, dynamic>) {
      throw const FormatException('Invalid violation objection.');
    }
    return CommunityViolation(
      id: _string(json, 'id', 'community violation'),
      ruleTitle: _string(json, 'ruleTitle', 'community violation'),
      description: _string(json, 'description', 'community violation'),
      evidenceUrls: _stringList(json, 'evidenceUrls', 'community violation'),
      fineAmount: _optionalInt(json, 'fineAmount', 'community violation'),
      dueDate: _optionalDate(json, 'dueDate', 'community violation'),
      status: status,
      outcome: _optionalString(json, 'outcome', 'community violation'),
      resolutionNote:
          _optionalString(json, 'resolutionNote', 'community violation'),
      createdAt: _date(json, 'createdAt', 'community violation'),
      objection: rawObjection == null
          ? null
          : CommunityViolationObjection.fromJson(rawObjection),
    );
  }
}

class CommunityRuleDocument {
  const CommunityRuleDocument({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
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

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException(
    'Invalid "$key" in $context; expected a string or null.',
  );
}

int? _optionalInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException(
    'Invalid "$key" in $context; expected a number or null.',
  );
}

List<String> _stringList(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException(
      'Invalid "$key" in $context; expected a list of strings.',
    );
  }
  return value.cast<String>();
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
  final value = _optionalString(json, key, context);
  if (value == null) return null;
  final date = DateTime.tryParse(value);
  if (date == null) throw FormatException('Invalid "$key" in $context.');
  return date;
}
