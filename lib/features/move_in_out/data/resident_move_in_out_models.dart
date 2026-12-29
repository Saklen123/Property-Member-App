class ResidentMoveChecklistItem {
  const ResidentMoveChecklistItem({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;

  factory ResidentMoveChecklistItem.fromJson(Object? value) {
    final json = _object(value, 'checklist item');
    return ResidentMoveChecklistItem(
      id: _string(json, 'id', 'checklist item'),
      label: _string(json, 'label', 'checklist item'),
    );
  }
}

class ResidentMoveEligibility {
  const ResidentMoveEligibility({
    required this.eligible,
    required this.code,
    required this.message,
    required this.unitLabel,
    required this.blockingReason,
    required this.occupantRole,
    required this.occupantName,
  });

  final bool eligible;
  final String? code;
  final String? message;
  final String? unitLabel;
  final String? blockingReason;
  final String? occupantRole;
  final String? occupantName;

  factory ResidentMoveEligibility.fromJson(Object? value) {
    final json = _object(value, 'move eligibility');
    return ResidentMoveEligibility(
      eligible: _boolean(json['eligible'], 'eligible'),
      code: _optionalString(json['code'], 'code'),
      message: _optionalString(json['message'], 'message'),
      unitLabel: _optionalString(json['unitLabel'], 'unitLabel'),
      blockingReason: _optionalString(json['blockingReason'], 'blockingReason'),
      occupantRole: _optionalString(json['occupantRole'], 'occupantRole'),
      occupantName: _optionalString(json['occupantName'], 'occupantName'),
    );
  }

  String get displayMessage => message?.trim().isNotEmpty == true
      ? message!.trim()
      : code == 'MOVE_OUT_ALREADY_IN_PROGRESS' || code == 'MOVE_OUT_PENDING'
          ? 'A Move-Out request is already in progress for your unit.'
          : 'This unit is not eligible for a new Move-In request.';
}

class ResidentMoveApprovalStep {
  const ResidentMoveApprovalStep({
    required this.label,
    required this.status,
    required this.actedByName,
    required this.actedByDesignation,
    required this.actedAt,
    required this.comment,
  });

  final String label;
  final String status;
  final String? actedByName;
  final String? actedByDesignation;
  final String? actedAt;
  final String? comment;

  factory ResidentMoveApprovalStep.fromJson(Object? value) {
    final json = _object(value, 'approval history');
    return ResidentMoveApprovalStep(
      label: _string(json, 'label', 'approval history'),
      status: _string(json, 'status', 'approval history'),
      actedByName: _optionalString(json['actedByName'], 'actedByName'),
      actedByDesignation:
          _optionalString(json['actedByDesignation'], 'actedByDesignation'),
      actedAt: _optionalString(json['actedAt'], 'actedAt'),
      comment: _optionalString(json['comment'], 'comment'),
    );
  }
}

class ResidentMoveApplication {
  const ResidentMoveApplication({
    required this.id,
    required this.unitLabel,
    required this.requestType,
    required this.applicationType,
    required this.ownerOrTenant,
    required this.applicantMembershipType,
    required this.applicantMembershipId,
    required this.applicantName,
    required this.applicantEmail,
    required this.applicantPhone,
    required this.moveInDate,
    required this.moveTime,
    required this.moverCompany,
    required this.aadhaarNumber,
    required this.panNumber,
    required this.passportNumber,
    required this.passportExpiry,
    required this.adultOccupants,
    required this.childOccupants,
    required this.petCount,
    required this.hasSpecialNeeds,
    required this.specialNeedsDetails,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.acknowledgedChecklist,
    required this.status,
    required this.canResidentEdit,
    required this.approvalHistory,
    required this.approvedStatusLabel,
    required this.rejectionReason,
  });

  final String id;
  final String unitLabel;
  final String requestType;
  final String applicationType;
  final String ownerOrTenant;
  final String? applicantMembershipType;
  final String? applicantMembershipId;
  final String applicantName;
  final String? applicantEmail;
  final String? applicantPhone;
  final String moveInDate;
  final String? moveTime;
  final String? moverCompany;
  final String? aadhaarNumber;
  final String? panNumber;
  final String? passportNumber;
  final String? passportExpiry;
  final int adultOccupants;
  final int childOccupants;
  final int petCount;
  final bool hasSpecialNeeds;
  final String? specialNeedsDetails;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final List<ResidentMoveChecklistItem> acknowledgedChecklist;
  final String status;
  final bool canResidentEdit;
  final List<ResidentMoveApprovalStep> approvalHistory;
  final String approvedStatusLabel;
  final String? rejectionReason;

  factory ResidentMoveApplication.fromJson(Object? value) {
    final json = _object(value, 'move application');
    final applicationType =
        _string(json, 'applicationType', 'move application');
    final requestType = json['requestType'] is String
        ? json['requestType'] as String
        : applicationType == 'MOVE_OUT'
            ? 'OUT'
            : 'IN';
    final ownerOrTenant = json['ownerOrTenant'] ?? json['ownerTenant'];
    final rawChecklist = json['acknowledgedChecklist'];
    final rawHistory = json['approvalHistory'];

    return ResidentMoveApplication(
      id: _string(json, 'id', 'move application'),
      unitLabel: _string(json, 'unitLabel', 'move application'),
      requestType: requestType,
      applicationType: applicationType,
      ownerOrTenant: _stringValue(ownerOrTenant, 'ownerOrTenant'),
      applicantMembershipType: _optionalString(
          json['applicantMembershipType'], 'applicantMembershipType'),
      applicantMembershipId: _optionalString(
          json['applicantMembershipId'], 'applicantMembershipId'),
      applicantName: _string(json, 'applicantName', 'move application'),
      applicantEmail: _optionalString(
        json['applicantEmail'] ?? json['email'],
        'applicantEmail',
      ),
      applicantPhone: _optionalString(
        json['applicantPhone'] ?? json['mobile'],
        'applicantPhone',
      ),
      moveInDate: _stringValue(
        json['moveInDate'] ?? json['moveDate'],
        'moveInDate',
      ),
      moveTime: _optionalString(json['moveTime'], 'moveTime'),
      moverCompany: _optionalString(
        json['moverCompany'] ?? json['moverCompanyName'],
        'moverCompany',
      ),
      aadhaarNumber: _optionalString(json['aadhaarNumber'], 'aadhaarNumber'),
      panNumber: _optionalString(json['panNumber'], 'panNumber'),
      passportNumber: _optionalString(json['passportNumber'], 'passportNumber'),
      passportExpiry: _optionalString(json['passportExpiry'], 'passportExpiry'),
      adultOccupants: _integer(json['adultOccupants'] ?? json['adults']),
      childOccupants: _integer(json['childOccupants'] ?? json['children']),
      petCount: _integer(json['petCount'] ?? json['pets']),
      hasSpecialNeeds: _boolean(json['hasSpecialNeeds'], 'hasSpecialNeeds'),
      specialNeedsDetails:
          _optionalString(json['specialNeedsDetails'], 'specialNeedsDetails'),
      emergencyContactName:
          _optionalString(json['emergencyContactName'], 'emergencyContactName'),
      emergencyContactPhone: _optionalString(
        json['emergencyContactPhone'],
        'emergencyContactPhone',
      ),
      acknowledgedChecklist: rawChecklist == null
          ? const []
          : _list(
              rawChecklist,
              ResidentMoveChecklistItem.fromJson,
              'acknowledged checklist',
            ),
      status: _stringValue(
        json['status'] ?? json['overallStatus'],
        'status',
      ),
      canResidentEdit: _boolean(json['canResidentEdit'], 'canResidentEdit'),
      approvalHistory: _list(
        rawHistory,
        ResidentMoveApprovalStep.fromJson,
        'approval history',
      ),
      approvedStatusLabel:
          _stringValue(json['approvedStatusLabel'], 'approvedStatusLabel'),
      rejectionReason:
          _optionalString(json['rejectionReason'], 'rejectionReason'),
    );
  }
}

class ResidentMoveApplicationPayload {
  const ResidentMoveApplicationPayload({
    required this.applicationType,
    required this.applicantName,
    required this.ownerOrTenant,
    required this.applicantMembershipType,
    required this.applicantMembershipId,
    required this.applicantEmail,
    required this.applicantPhone,
    required this.moveInDate,
    required this.moveTime,
    required this.moverCompany,
    required this.aadhaarNumber,
    required this.panNumber,
    required this.passportNumber,
    required this.passportExpiry,
    required this.adultOccupants,
    required this.childOccupants,
    required this.petCount,
    required this.hasSpecialNeeds,
    required this.specialNeedsDetails,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.acknowledgedChecklist,
  });

  final String applicationType;
  final String applicantName;
  final String ownerOrTenant;
  final String? applicantMembershipType;
  final String? applicantMembershipId;
  final String? applicantEmail;
  final String? applicantPhone;
  final String moveInDate;
  final String? moveTime;
  final String? moverCompany;
  final String? aadhaarNumber;
  final String? panNumber;
  final String? passportNumber;
  final String? passportExpiry;
  final int adultOccupants;
  final int childOccupants;
  final int petCount;
  final bool hasSpecialNeeds;
  final String? specialNeedsDetails;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final List<ResidentMoveChecklistItem> acknowledgedChecklist;

  Map<String, Object?> toJson() => {
        'applicationType': applicationType,
        'applicantName': applicantName,
        'ownerOrTenant': ownerOrTenant,
        'applicantMembershipType': applicantMembershipType,
        'applicantMembershipId': applicantMembershipId,
        'applicantEmail': applicantEmail,
        'applicantPhone': applicantPhone,
        'moveInDate': moveInDate,
        'moveTime': moveTime,
        'moverCompany': moverCompany,
        'aadhaarNumber': aadhaarNumber,
        'panNumber': panNumber,
        'passportNumber': passportNumber,
        'passportExpiry': passportExpiry,
        'adultOccupants': adultOccupants,
        'childOccupants': childOccupants,
        'petCount': petCount,
        'hasSpecialNeeds': hasSpecialNeeds,
        'specialNeedsDetails': specialNeedsDetails,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'acknowledgedChecklist': acknowledgedChecklist
            .map((item) => {'id': item.id, 'label': item.label})
            .toList(),
      };
}

Map<String, dynamic> _object(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _string(Map<String, dynamic> json, String key, [String? context]) =>
    _stringValue(json[key], key, context);

String _stringValue(Object? value, String key, [String? context]) {
  if (value is String) return value;
  throw FormatException(
      'Invalid "$key" in ${context ?? 'response'}; expected a string.');
}

String? _optionalString(Object? value, String key) {
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid "$key"; expected a string or null.');
}

int _integer(Object? value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw const FormatException('Expected a number in move application.');
}

bool _boolean(Object? value, String key) {
  if (value is bool) return value;
  throw FormatException('Invalid "$key"; expected a boolean.');
}

List<T> _list<T>(
  Object? value,
  T Function(Object?) parse,
  String context,
) {
  if (value is! List) {
    throw FormatException('Invalid $context; expected a list.');
  }
  return [
    for (var index = 0; index < value.length; index++)
      _parseItem(value[index], parse, context, index),
  ];
}

T _parseItem<T>(
  Object? value,
  T Function(Object?) parse,
  String context,
  int index,
) {
  try {
    return parse(value);
  } on FormatException catch (error) {
    throw FormatException(
        'Invalid $context item ${index + 1}: ${error.message}');
  }
}
