class SocietyAdminCommunityForm {
  const SocietyAdminCommunityForm({
    required this.id,
    required this.title,
    required this.description,
    required this.audience,
    required this.status,
    required this.expiresAt,
  });

  final String id;
  final String title;
  final String? description;
  final String audience;
  final String status;
  final DateTime? expiresAt;

  factory SocietyAdminCommunityForm.fromJson(Object? value) {
    final json = _object(value, 'community form');
    return SocietyAdminCommunityForm(
      id: _string(json, 'id', 'community form'),
      title: _string(json, 'title', 'community form'),
      description: _optionalString(json, 'description', 'community form'),
      audience: _string(json, 'audience', 'community form'),
      status: _string(json, 'status', 'community form'),
      expiresAt: _optionalDate(json, 'expiresAt', 'community form'),
    );
  }
}

class SocietyAdminCommunityFormQuestion {
  const SocietyAdminCommunityFormQuestion({
    required this.label,
    required this.type,
    required this.required,
    required this.options,
  });

  final String label;
  final String type;
  final bool required;
  final List<String> options;

  factory SocietyAdminCommunityFormQuestion.fromJson(Object? value) {
    final json = _object(value, 'community form question');
    return SocietyAdminCommunityFormQuestion(
      label: _string(json, 'label', 'community form question'),
      type: _string(json, 'type', 'community form question'),
      required: _bool(json, 'required', 'community form question'),
      options: _stringList(json, 'options', 'community form question'),
    );
  }
}

class SocietyAdminCommunityFormDetails {
  const SocietyAdminCommunityFormDetails({
    required this.form,
    required this.questions,
  });

  final SocietyAdminCommunityForm form;
  final List<SocietyAdminCommunityFormQuestion> questions;

  factory SocietyAdminCommunityFormDetails.fromJson(Object? value) {
    final json = _object(value, 'community form details');
    return SocietyAdminCommunityFormDetails(
      form: SocietyAdminCommunityForm.fromJson(json['form']),
      questions: _list(
        json['questions'],
        SocietyAdminCommunityFormQuestion.fromJson,
        'community form questions',
      ),
    );
  }
}

class SocietyAdminCommunityFormDocument {
  const SocietyAdminCommunityFormDocument({
    required this.label,
    required this.fileUrl,
    required this.uploadedByName,
    required this.createdAt,
  });

  final String label;
  final String fileUrl;
  final String? uploadedByName;
  final DateTime createdAt;

  factory SocietyAdminCommunityFormDocument.fromJson(Object? value) {
    final json = _object(value, 'community form document');
    return SocietyAdminCommunityFormDocument(
      label: _string(json, 'label', 'community form document'),
      fileUrl: _string(json, 'fileUrl', 'community form document'),
      uploadedByName:
          _optionalString(json, 'uploadedByName', 'community form document'),
      createdAt: _date(json, 'createdAt', 'community form document'),
    );
  }
}

class SocietyAdminCommunityFormAnswer {
  const SocietyAdminCommunityFormAnswer({
    required this.label,
    required this.value,
  });

  final String label;
  final Object value;

  factory SocietyAdminCommunityFormAnswer.fromJson(Object? value) {
    final json = _object(value, 'community form answer');
    final answerValue = json['value'];
    if (answerValue is! String &&
        (answerValue is! List || answerValue.any((item) => item is! String))) {
      throw const FormatException('Invalid answer value.');
    }
    return SocietyAdminCommunityFormAnswer(
      label: _string(json, 'label', 'community form answer'),
      value: answerValue is List
          ? answerValue.cast<String>()
          : answerValue as String,
    );
  }
}

class SocietyAdminCommunityFormResponse {
  const SocietyAdminCommunityFormResponse({
    required this.unitLabel,
    required this.submittedByName,
    required this.submittedAt,
    required this.answers,
  });

  final String unitLabel;
  final String submittedByName;
  final DateTime submittedAt;
  final List<SocietyAdminCommunityFormAnswer> answers;

  factory SocietyAdminCommunityFormResponse.fromJson(Object? value) {
    final json = _object(value, 'community form response');
    return SocietyAdminCommunityFormResponse(
      unitLabel: _string(json, 'unitLabel', 'community form response'),
      submittedByName:
          _string(json, 'submittedByName', 'community form response'),
      submittedAt: _date(json, 'submittedAt', 'community form response'),
      answers: _list(
        json['answers'],
        SocietyAdminCommunityFormAnswer.fromJson,
        'community form answers',
      ),
    );
  }
}

class SocietyAdminCommunityFormsData {
  const SocietyAdminCommunityFormsData({
    required this.forms,
    required this.documents,
  });

  final List<SocietyAdminCommunityForm> forms;
  final List<SocietyAdminCommunityFormDocument> documents;
}

List<T> _list<T>(
  Object? value,
  T Function(Object?) parse,
  String context,
) {
  if (value is! List) {
    throw FormatException('Expected a list for $context.');
  }
  return List.unmodifiable(value.map(parse));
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

bool _bool(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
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

DateTime? _optionalDate(Map<String, dynamic> json, String key, String context) {
  final value = _optionalString(json, key, context);
  if (value == null) return null;
  final date = DateTime.tryParse(value);
  if (date == null) throw FormatException('Invalid "$key" in $context.');
  return date;
}
