class ResidentCommunityFormQuestion {
  const ResidentCommunityFormQuestion({
    required this.id,
    required this.formId,
    required this.sortOrder,
    required this.type,
    required this.label,
    required this.required,
    required this.options,
  });

  final String id;
  final String formId;
  final int sortOrder;
  final String type;
  final String label;
  final bool required;
  final List<String> options;

  factory ResidentCommunityFormQuestion.fromJson(Object? value) {
    final json = _object(value, 'form question');
    final type = _string(json, 'type', 'form question');
    if (!const {
      'SHORT_TEXT',
      'PARAGRAPH',
      'SINGLE_CHOICE',
      'MULTI_CHOICE',
      'DROPDOWN',
      'FILE_UPLOAD',
    }.contains(type)) {
      throw FormatException('Unknown community form question type: $type');
    }
    return ResidentCommunityFormQuestion(
      id: _string(json, 'id', 'form question'),
      formId: _string(json, 'formId', 'form question'),
      sortOrder: _int(json, 'sortOrder', 'form question'),
      type: type,
      label: _string(json, 'label', 'form question'),
      required: _bool(json, 'required', 'form question'),
      options: _stringList(json, 'options', 'form question'),
    );
  }
}

class ResidentCommunityForm {
  const ResidentCommunityForm({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.expiresAt,
  });

  final String id;
  final String title;
  final String? description;
  final String status;
  final DateTime? expiresAt;

  factory ResidentCommunityForm.fromJson(Object? value) {
    final json = _object(value, 'community form');
    return ResidentCommunityForm(
      id: _string(json, 'id', 'community form'),
      title: _string(json, 'title', 'community form'),
      description: _optionalString(json, 'description', 'community form'),
      status: _string(json, 'status', 'community form'),
      expiresAt: _optionalDate(json, 'expiresAt', 'community form'),
    );
  }
}

class ResidentCommunityFormWithQuestions {
  const ResidentCommunityFormWithQuestions({
    required this.form,
    required this.questions,
  });

  final ResidentCommunityForm form;
  final List<ResidentCommunityFormQuestion> questions;

  factory ResidentCommunityFormWithQuestions.fromJson(Object? value) {
    final json = _object(value, 'community form with questions');
    final questions = _list(
      json['questions'],
      ResidentCommunityFormQuestion.fromJson,
      'form questions',
    )..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return ResidentCommunityFormWithQuestions(
      form: ResidentCommunityForm.fromJson(json['form']),
      questions: questions,
    );
  }
}

class ResidentSubmittedCommunityForm {
  const ResidentSubmittedCommunityForm({
    required this.form,
    required this.submittedAt,
  });

  final ResidentCommunityForm form;
  final DateTime submittedAt;

  factory ResidentSubmittedCommunityForm.fromJson(Object? value) {
    final json = _object(value, 'submitted community form');
    return ResidentSubmittedCommunityForm(
      form: ResidentCommunityForm.fromJson(json['form']),
      submittedAt: _date(json, 'submittedAt', 'submitted community form'),
    );
  }
}

class ResidentCommunityFormsResult {
  const ResidentCommunityFormsResult({
    required this.toFill,
    required this.submitted,
  });

  final List<ResidentCommunityFormWithQuestions> toFill;
  final List<ResidentSubmittedCommunityForm> submitted;

  factory ResidentCommunityFormsResult.fromJson(Object? value) {
    final json = _object(value, 'resident community forms');
    return ResidentCommunityFormsResult(
      toFill: _list(
        json['toFill'],
        ResidentCommunityFormWithQuestions.fromJson,
        'forms to fill',
      ),
      submitted: _list(
        json['submitted'],
        ResidentSubmittedCommunityForm.fromJson,
        'submitted forms',
      ),
    );
  }
}

List<T> _list<T>(
  Object? value,
  T Function(Object?) parse,
  String context,
) {
  if (value is! List) {
    throw FormatException('Expected a list for $context.');
  }
  return value.map(parse).toList(growable: true);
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

int _int(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context; expected a number.');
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
