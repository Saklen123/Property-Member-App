class SocietyAdminParkingFloor {
  const SocietyAdminParkingFloor({
    required this.id,
    required this.code,
    required this.label,
    required this.slotCount,
  });

  final String id;
  final String code;
  final String label;
  final int slotCount;

  factory SocietyAdminParkingFloor.fromJson(Object? value) {
    final json = _object(value, 'parking floor');
    return SocietyAdminParkingFloor(
      id: _string(json, 'id', 'parking floor'),
      code: _string(json, 'code', 'parking floor'),
      label: _string(json, 'label', 'parking floor'),
      slotCount: _integer(json, 'slotCount', 'parking floor'),
    );
  }
}

class SocietyAdminParkingAssignment {
  const SocietyAdminParkingAssignment({
    required this.id,
    required this.unitId,
    required this.unitLabel,
    required this.memberName,
    required this.residentName,
    required this.vehicleNo,
    required this.vehicleType,
    required this.stickerNo,
    required this.makeModel,
    required this.color,
    required this.rfid,
    required this.fromDate,
    required this.toDate,
    required this.comment,
  });

  final String id;
  final String unitId;
  final String unitLabel;
  final String? memberName;
  final String? residentName;
  final String? vehicleNo;
  final String? vehicleType;
  final String? stickerNo;
  final String? makeModel;
  final String? color;
  final String? rfid;
  final String? fromDate;
  final String? toDate;
  final String? comment;

  factory SocietyAdminParkingAssignment.fromJson(Object? value) {
    final json = _object(value, 'parking assignment');
    return SocietyAdminParkingAssignment(
      id: _string(json, 'id', 'parking assignment'),
      unitId: _string(json, 'unitId', 'parking assignment'),
      unitLabel: _string(json, 'unitLabel', 'parking assignment'),
      memberName: _optionalString(json, 'memberName', 'parking assignment'),
      residentName: _optionalString(json, 'residentName', 'parking assignment'),
      vehicleNo: _optionalString(json, 'vehicleNo', 'parking assignment'),
      vehicleType: _optionalString(json, 'vehicleType', 'parking assignment'),
      stickerNo: _optionalString(json, 'stickerNo', 'parking assignment'),
      makeModel: _optionalString(json, 'makeModel', 'parking assignment'),
      color: _optionalString(json, 'color', 'parking assignment'),
      rfid: _optionalString(json, 'rfid', 'parking assignment'),
      fromDate: _optionalString(json, 'fromDate', 'parking assignment'),
      toDate: _optionalString(json, 'toDate', 'parking assignment'),
      comment: _optionalString(json, 'comment', 'parking assignment'),
    );
  }
}

class SocietyAdminParkingSlot {
  const SocietyAdminParkingSlot({
    required this.id,
    required this.floorId,
    required this.floorLabel,
    required this.slotNo,
    required this.comment,
    required this.assignment,
  });

  final String id;
  final String floorId;
  final String? floorLabel;
  final String slotNo;
  final String? comment;
  final SocietyAdminParkingAssignment? assignment;

  factory SocietyAdminParkingSlot.fromJson(Object? value) {
    final json = _object(value, 'parking slot');
    final assignment = json['assignment'];
    if (assignment != null && assignment is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid "assignment" in parking slot; expected an object or null.',
      );
    }
    return SocietyAdminParkingSlot(
      id: _string(json, 'id', 'parking slot'),
      floorId: _string(json, 'floorId', 'parking slot'),
      floorLabel: _optionalString(json, 'floorLabel', 'parking slot'),
      slotNo: _string(json, 'slotNo', 'parking slot'),
      comment: _optionalString(json, 'comment', 'parking slot'),
      assignment: assignment == null
          ? null
          : SocietyAdminParkingAssignment.fromJson(assignment),
    );
  }
}

class SocietyAdminParkingBike {
  const SocietyAdminParkingBike({
    required this.id,
    required this.floorId,
    required this.floorLabel,
    required this.unitId,
    required this.unitLabel,
    required this.memberName,
    required this.vehicleNo,
    required this.makeModel,
    required this.color,
    required this.stickerNo,
    required this.rfid,
    required this.comment,
  });

  final String id;
  final String floorId;
  final String? floorLabel;
  final String unitId;
  final String unitLabel;
  final String? memberName;
  final String? vehicleNo;
  final String? makeModel;
  final String? color;
  final String? stickerNo;
  final String? rfid;
  final String? comment;

  factory SocietyAdminParkingBike.fromJson(Object? value) {
    final json = _object(value, 'parking bike');
    return SocietyAdminParkingBike(
      id: _string(json, 'id', 'parking bike'),
      floorId: _string(json, 'floorId', 'parking bike'),
      floorLabel: _optionalString(json, 'floorLabel', 'parking bike'),
      unitId: _string(json, 'unitId', 'parking bike'),
      unitLabel: _string(json, 'unitLabel', 'parking bike'),
      memberName: _optionalString(json, 'memberName', 'parking bike'),
      vehicleNo: _optionalString(json, 'vehicleNo', 'parking bike'),
      makeModel: _optionalString(json, 'makeModel', 'parking bike'),
      color: _optionalString(json, 'color', 'parking bike'),
      stickerNo: _optionalString(json, 'stickerNo', 'parking bike'),
      rfid: _optionalString(json, 'rfid', 'parking bike'),
      comment: _optionalString(json, 'comment', 'parking bike'),
    );
  }
}

class SocietyAdminParkingData {
  const SocietyAdminParkingData({
    required this.floors,
    required this.slots,
    required this.bikes,
  });

  final List<SocietyAdminParkingFloor> floors;
  final List<SocietyAdminParkingSlot> slots;
  final List<SocietyAdminParkingBike> bikes;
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
