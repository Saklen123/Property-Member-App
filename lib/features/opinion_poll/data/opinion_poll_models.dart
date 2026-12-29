typedef JsonMap = Map<String, dynamic>;

JsonMap _object(Object? value, String context) {
  if (value is JsonMap) return value;
  throw FormatException('Expected an object for $context.');
}

List<Object?> _list(JsonMap json, String key, String context) {
  final value = json[key];
  if (value is List) return value.cast<Object?>();
  throw FormatException('Expected a list for "$key" in $context.');
}

String _string(JsonMap json, String key, String context) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Expected "$key" to be a string in $context.');
}

String? _optionalString(JsonMap json, String key, String context) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Expected "$key" to be a string or null in $context.');
}

bool _boolean(JsonMap json, String key, String context) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Expected "$key" to be a bool in $context.');
}

int _integer(JsonMap json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Expected "$key" to be an integer in $context.');
}

double _decimal(JsonMap json, String key, String context) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw FormatException('Expected "$key" to be a number in $context.');
}

class OpinionPollOption {
  const OpinionPollOption({
    required this.id,
    required this.label,
    required this.sortOrder,
    required this.voteCount,
    required this.percentage,
  });

  final String id;
  final String label;
  final int sortOrder;
  final int voteCount;
  final double percentage;

  factory OpinionPollOption.fromJson(Object? value) {
    final json = _object(value, 'poll option');
    return OpinionPollOption(
      id: _string(json, 'id', 'poll option'),
      label: _string(json, 'label', 'poll option'),
      sortOrder: _integer(json, 'sortOrder', 'poll option'),
      voteCount: _integer(json, 'voteCount', 'poll option'),
      percentage: _decimal(json, 'percentage', 'poll option'),
    );
  }
}

class OpinionPollMyResponse {
  const OpinionPollMyResponse({
    required this.selectedOptionIds,
    required this.selectedLabels,
    required this.respondedAt,
  });

  final List<String> selectedOptionIds;
  final List<String> selectedLabels;
  final String respondedAt;

  factory OpinionPollMyResponse.fromJson(Object? value) {
    final json = _object(value, 'my poll response');
    return OpinionPollMyResponse(
      selectedOptionIds: _stringList(json, 'selectedOptionIds'),
      selectedLabels: _stringList(json, 'selectedLabels'),
      respondedAt: _string(json, 'respondedAt', 'my poll response'),
    );
  }
}

class SocietyOpinionPoll {
  const SocietyOpinionPoll({
    required this.id,
    required this.title,
    required this.description,
    required this.audience,
    required this.publishAt,
    required this.allowMultiple,
    required this.expiresAt,
    required this.status,
    required this.effectiveStatus,
    required this.createdByName,
    required this.createdByDesignation,
    required this.createdAt,
    required this.options,
    required this.totalRespondents,
  });

  final String id;
  final String title;
  final String? description;
  final String audience;
  final String? publishAt;
  final bool allowMultiple;
  final String expiresAt;
  final String status;
  final String effectiveStatus;
  final String createdByName;
  final String? createdByDesignation;
  final String createdAt;
  final List<OpinionPollOption> options;
  final int totalRespondents;

  factory SocietyOpinionPoll.fromJson(Object? value) {
    final json = _object(value, 'society poll');
    return SocietyOpinionPoll(
      id: _string(json, 'id', 'society poll'),
      title: _string(json, 'title', 'society poll'),
      description: _optionalString(json, 'description', 'society poll'),
      audience: _string(json, 'audience', 'society poll'),
      publishAt: _optionalString(json, 'publishAt', 'society poll'),
      allowMultiple: _boolean(json, 'allowMultiple', 'society poll'),
      expiresAt: _string(json, 'expiresAt', 'society poll'),
      status: _string(json, 'status', 'society poll'),
      effectiveStatus: _string(json, 'effectiveStatus', 'society poll'),
      createdByName: _string(json, 'createdByName', 'society poll'),
      createdByDesignation:
          _optionalString(json, 'createdByDesignation', 'society poll'),
      createdAt: _string(json, 'createdAt', 'society poll'),
      options: _mappedList(json, 'options', 'society poll',
          OpinionPollOption.fromJson),
      totalRespondents: _integer(json, 'totalRespondents', 'society poll'),
    );
  }
}

class ResidentOpinionPoll {
  const ResidentOpinionPoll({
    required this.id,
    required this.title,
    required this.description,
    required this.allowMultiple,
    required this.expiresAt,
    required this.status,
    required this.effectiveStatus,
    required this.createdAt,
    required this.options,
    required this.totalVoters,
    required this.myResponse,
  });

  final String id;
  final String title;
  final String? description;
  final bool allowMultiple;
  final String expiresAt;
  final String status;
  final String effectiveStatus;
  final String createdAt;
  final List<OpinionPollOption> options;
  final int totalVoters;
  final OpinionPollMyResponse? myResponse;

  factory ResidentOpinionPoll.fromJson(Object? value) {
    final json = _object(value, 'resident poll');
    final response = json['myResponse'];
    return ResidentOpinionPoll(
      id: _string(json, 'id', 'resident poll'),
      title: _string(json, 'title', 'resident poll'),
      description: _optionalString(json, 'description', 'resident poll'),
      allowMultiple: _boolean(json, 'allowMultiple', 'resident poll'),
      expiresAt: _string(json, 'expiresAt', 'resident poll'),
      status: _string(json, 'status', 'resident poll'),
      effectiveStatus: _string(json, 'effectiveStatus', 'resident poll'),
      createdAt: _string(json, 'createdAt', 'resident poll'),
      options: _mappedList(
          json, 'options', 'resident poll', OpinionPollOption.fromJson),
      totalVoters: _integer(json, 'totalVoters', 'resident poll'),
      myResponse:
          response == null ? null : OpinionPollMyResponse.fromJson(response),
    );
  }
}

class ResidentOpinionPollResponse {
  const ResidentOpinionPollResponse({
    required this.pollId,
    required this.pollTitle,
    required this.status,
    required this.effectiveStatus,
    required this.expiresAt,
    required this.description,
    required this.allowMultiple,
    required this.createdAt,
    required this.options,
    required this.selectedOptions,
    required this.respondedAt,
  });

  final String pollId;
  final String pollTitle;
  final String status;
  final String effectiveStatus;
  final String expiresAt;
  final String? description;
  final bool allowMultiple;
  final String createdAt;
  final List<OpinionPollOption> options;
  final List<String> selectedOptions;
  final String respondedAt;

  factory ResidentOpinionPollResponse.fromJson(Object? value) {
    final json = _object(value, 'resident response');
    return ResidentOpinionPollResponse(
      pollId: _string(json, 'pollId', 'resident response'),
      pollTitle: _string(json, 'pollTitle', 'resident response'),
      status: _string(json, 'status', 'resident response'),
      effectiveStatus: _string(json, 'effectiveStatus', 'resident response'),
      expiresAt: _string(json, 'expiresAt', 'resident response'),
      description: _optionalString(json, 'description', 'resident response'),
      allowMultiple: _boolean(json, 'allowMultiple', 'resident response'),
      createdAt: _string(json, 'createdAt', 'resident response'),
      options: _mappedList(
          json, 'options', 'resident response', OpinionPollOption.fromJson),
      selectedOptions: _stringList(json, 'selectedOptions'),
      respondedAt: _string(json, 'respondedAt', 'resident response'),
    );
  }
}

class OpinionPollResponseRow {
  const OpinionPollResponseRow({
    required this.srNo,
    required this.residentName,
    required this.unit,
    required this.response,
    required this.responseDateTime,
  });

  final int srNo;
  final String residentName;
  final String unit;
  final List<String> response;
  final String responseDateTime;

  factory OpinionPollResponseRow.fromJson(Object? value) {
    final json = _object(value, 'response row');
    return OpinionPollResponseRow(
      srNo: _integer(json, 'srNo', 'response row'),
      residentName: _string(json, 'residentName', 'response row'),
      unit: _string(json, 'unit', 'response row'),
      response: _stringList(json, 'response'),
      responseDateTime: _string(json, 'responseDateTime', 'response row'),
    );
  }
}

class SocietyOpinionPollResponses {
  const SocietyOpinionPollResponses({
    required this.pollTitle,
    required this.totalRespondents,
    required this.totalEligibleResidents,
    required this.responseRate,
    required this.rows,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final String pollTitle;
  final int totalRespondents;
  final int totalEligibleResidents;
  final double responseRate;
  final List<OpinionPollResponseRow> rows;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  factory SocietyOpinionPollResponses.fromJson(Object? value) {
    final json = _object(value, 'poll response report');
    final poll = _object(json['poll'], 'poll response report metadata');
    final summary = _object(json['summary'], 'poll response summary');
    final pagination = _object(json['pagination'], 'poll pagination');
    return SocietyOpinionPollResponses(
      pollTitle: _string(poll, 'title', 'poll response report metadata'),
      totalRespondents:
          _integer(summary, 'totalRespondents', 'poll response summary'),
      totalEligibleResidents: _integer(
          summary, 'totalEligibleResidents', 'poll response summary'),
      responseRate: _decimal(summary, 'responseRate', 'poll response summary'),
      rows: _mappedList(
          json, 'rows', 'poll response report', OpinionPollResponseRow.fromJson),
      page: _integer(pagination, 'page', 'poll pagination'),
      limit: _integer(pagination, 'limit', 'poll pagination'),
      total: _integer(pagination, 'total', 'poll pagination'),
      totalPages: _integer(pagination, 'totalPages', 'poll pagination'),
    );
  }
}

List<T> _mappedList<T>(
  JsonMap json,
  String key,
  String context,
  T Function(Object?) parse,
) {
  final values = _list(json, key, context);
  final result = <T>[];
  for (var index = 0; index < values.length; index++) {
    try {
      result.add(parse(values[index]));
    } on FormatException catch (error) {
      throw FormatException(
        'Invalid "$key" item ${index + 1} in $context: ${error.message}',
      );
    }
  }
  return List.unmodifiable(result);
}

List<String> _stringList(JsonMap json, String key) {
  final values = _list(json, key, 'poll response');
  for (var index = 0; index < values.length; index++) {
    if (values[index] is! String) {
      throw FormatException(
        'Expected "$key" item ${index + 1} to be a string.',
      );
    }
  }
  return List.unmodifiable(values.cast<String>());
}
