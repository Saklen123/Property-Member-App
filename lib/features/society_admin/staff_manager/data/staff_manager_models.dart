enum SocietyAdminStaffCategory {
  siteStaff('SITE_STAFF', 'Site Staff'),
  residentStaff('RESIDENT_STAFF', 'Resident Staff');

  const SocietyAdminStaffCategory(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum SocietyAdminStaffStatus {
  active('ACTIVE', 'Active'),
  temporary('TEMPORARY', 'Temporary'),
  retired('RETIRED', 'Retired'),
  blacklisted('BLACKLISTED', 'Blacklisted');

  const SocietyAdminStaffStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class SocietyAdminStaffMember {
  const SocietyAdminStaffMember({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.status,
    required this.employmentType,
    required this.startDate,
    required this.documentCount,
    this.dateOfBirth,
    this.gender,
    this.designation,
    this.department,
    this.phone,
    this.email,
    this.address,
    this.exitDate,
    this.statusOverride,
    this.statusNote,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.emergencyContactAddress,
    this.unitId,
    this.unitNumber,
    this.unitBlockName,
    this.unitIds = const [],
    this.unitNumbers = const [],
    this.unitBlockNames = const [],
    this.shiftNames = const [],
  });

  final String id;
  final String code;
  final String name;
  final SocietyAdminStaffCategory category;
  final SocietyAdminStaffStatus status;
  final String employmentType;
  final String startDate;
  final int documentCount;
  final String? dateOfBirth;
  final String? gender;
  final String? designation;
  final String? department;
  final String? phone;
  final String? email;
  final String? address;
  final String? exitDate;
  final String? statusOverride;
  final String? statusNote;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactAddress;
  final String? unitId;
  final String? unitNumber;
  final String? unitBlockName;
  final List<String> unitIds;
  final List<String> unitNumbers;
  final List<String> unitBlockNames;
  final List<String> shiftNames;

  factory SocietyAdminStaffMember.fromJson(Object? value) {
    final json = _object(value, 'staff member');
    return SocietyAdminStaffMember(
      id: _string(json, 'id', 'staff member'),
      code: _string(json, 'code', 'staff member'),
      name: _string(json, 'name', 'staff member'),
      category: SocietyAdminStaffCategory.values.firstWhere(
        (category) =>
            category.apiValue == _string(json, 'category', 'staff member'),
        orElse: () => throw const FormatException(
          'Invalid "category" in staff member.',
        ),
      ),
      status: SocietyAdminStaffStatus.values.firstWhere(
        (status) => status.apiValue == _string(json, 'status', 'staff member'),
        orElse: () => throw const FormatException(
          'Invalid "status" in staff member.',
        ),
      ),
      employmentType: _string(json, 'employmentType', 'staff member'),
      startDate: _string(json, 'startDate', 'staff member'),
      documentCount: _integer(json, 'documentCount', 'staff member'),
      dateOfBirth: _optionalString(json, 'dateOfBirth', 'staff member'),
      gender: _optionalString(json, 'gender', 'staff member'),
      designation: _optionalString(json, 'designation', 'staff member'),
      department: _optionalString(json, 'department', 'staff member'),
      phone: _optionalString(json, 'phone', 'staff member'),
      email: _optionalString(json, 'email', 'staff member'),
      address: _optionalString(json, 'address', 'staff member'),
      exitDate: _optionalString(json, 'exitDate', 'staff member'),
      statusOverride: _optionalString(json, 'statusOverride', 'staff member'),
      statusNote: _optionalString(json, 'statusNote', 'staff member'),
      emergencyContactName:
          _optionalString(json, 'emergencyContactName', 'staff member'),
      emergencyContactPhone:
          _optionalString(json, 'emergencyContactPhone', 'staff member'),
      emergencyContactAddress:
          _optionalString(json, 'emergencyContactAddress', 'staff member'),
      unitId: _optionalString(json, 'unitId', 'staff member'),
      unitNumber: _optionalString(json, 'unitNumber', 'staff member'),
      unitBlockName: _optionalString(json, 'unitBlockName', 'staff member'),
      unitIds: _stringList(json, 'unitIds', 'staff member'),
      unitNumbers: _stringList(json, 'unitNumbers', 'staff member'),
      unitBlockNames: _stringList(json, 'unitBlockNames', 'staff member'),
      shiftNames: _stringList(json, 'shiftNames', 'staff member'),
    );
  }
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

int _integer(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

List<String> _stringList(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return const [];
  if (value is List && value.every((item) => item is String)) {
    return List<String>.unmodifiable(value.cast<String>());
  }
  throw FormatException('Invalid "$key" in $context; expected a string list.');
}
