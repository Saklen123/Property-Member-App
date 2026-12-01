class ResidentVisitorSummary {
  const ResidentVisitorSummary({
    required this.total,
    required this.currentIn,
    required this.currentOut,
    required this.preApproved,
  });

  final int total;
  final int currentIn;
  final int currentOut;
  final int preApproved;

  factory ResidentVisitorSummary.fromJson(Object? value) {
    final json = _object(value, 'visitor summary');
    return ResidentVisitorSummary(
      total: _int(json, 'total', 'visitor summary'),
      currentIn: _int(json, 'currentIn', 'visitor summary'),
      currentOut: _int(json, 'currentOut', 'visitor summary'),
      preApproved: _int(json, 'preApproved', 'visitor summary'),
    );
  }
}

class ResidentVisitorLog {
  const ResidentVisitorLog({
    required this.id,
    required this.name,
    required this.mobileNumber,
    required this.vehicleNumber,
    required this.note,
    required this.entryReasonName,
    required this.status,
    required this.checkedInAt,
    required this.checkedOutAt,
  });

  final String id;
  final String name;
  final String mobileNumber;
  final String? vehicleNumber;
  final String? note;
  final String? entryReasonName;
  final String status;
  final DateTime checkedInAt;
  final DateTime? checkedOutAt;

  factory ResidentVisitorLog.fromJson(Object? value) {
    final json = _object(value, 'visitor log');
    final status = _string(json, 'status', 'visitor log');
    if (!const {'CHECKED_IN', 'CHECKED_OUT'}.contains(status)) {
      throw FormatException('Unknown visitor log status: $status');
    }
    return ResidentVisitorLog(
      id: _string(json, 'id', 'visitor log'),
      name: _string(json, 'name', 'visitor log'),
      mobileNumber: _string(json, 'mobileNumber', 'visitor log'),
      vehicleNumber: _optionalString(json, 'vehicleNumber', 'visitor log'),
      note: _optionalString(json, 'note', 'visitor log'),
      entryReasonName: _optionalString(json, 'entryReasonName', 'visitor log'),
      status: status,
      checkedInAt: _date(json, 'checkedInAt', 'visitor log'),
      checkedOutAt: _optionalDate(json, 'checkedOutAt', 'visitor log'),
    );
  }
}

class ResidentExpectedVisitor {
  const ResidentExpectedVisitor({
    required this.id,
    required this.expectedName,
    required this.phone,
    required this.visitorType,
    required this.expectedDate,
    required this.expectedTime,
    required this.vehicleNumber,
    required this.notes,
    required this.visitorCode,
    required this.guestCount,
    required this.idProof,
    required this.status,
  });

  final String id;
  final String expectedName;
  final String? phone;
  final String? visitorType;
  final DateTime expectedDate;
  final String? expectedTime;
  final String? vehicleNumber;
  final String? notes;
  final String? visitorCode;
  final int? guestCount;
  final String? idProof;
  final String status;

  bool get canEdit => status == 'PRE_APPROVED' || status == 'EXPECTED';

  factory ResidentExpectedVisitor.fromJson(Object? value) {
    final json = _object(value, 'expected visitor');
    final status = _string(json, 'status', 'expected visitor');
    if (!const {
      'EXPECTED',
      'PRE_APPROVED',
      'CHECKED_IN',
      'CANCELLED',
    }.contains(status)) {
      throw FormatException('Unknown expected visitor status: $status');
    }
    final guestCount = json['guestCount'];
    if (guestCount != null && guestCount is! num) {
      throw const FormatException(
        'Invalid "guestCount" in expected visitor.',
      );
    }
    return ResidentExpectedVisitor(
      id: _string(json, 'id', 'expected visitor'),
      expectedName: _string(json, 'expectedName', 'expected visitor'),
      phone: _optionalString(json, 'phone', 'expected visitor'),
      visitorType: _optionalString(json, 'visitorType', 'expected visitor'),
      expectedDate: _date(json, 'expectedDate', 'expected visitor'),
      expectedTime: _optionalString(json, 'expectedTime', 'expected visitor'),
      vehicleNumber: _optionalString(json, 'vehicleNumber', 'expected visitor'),
      notes: _optionalString(json, 'notes', 'expected visitor'),
      visitorCode: _optionalString(json, 'visitorCode', 'expected visitor'),
      guestCount: (guestCount as num?)?.toInt(),
      idProof: _optionalString(json, 'idProof', 'expected visitor'),
      status: status,
    );
  }
}

class ResidentVisitorsData {
  const ResidentVisitorsData({
    required this.summary,
    required this.logs,
    required this.expectedVisitors,
  });

  final ResidentVisitorSummary summary;
  final List<ResidentVisitorLog> logs;
  final List<ResidentExpectedVisitor> expectedVisitors;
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

DateTime _date(Map<String, dynamic> json, String key, String context) {
  final value = DateTime.tryParse(_string(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}

DateTime? _optionalDate(Map<String, dynamic> json, String key, String context) {
  final rawValue = json[key];
  if (rawValue == null) return null;
  final value = DateTime.tryParse(_string(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}
