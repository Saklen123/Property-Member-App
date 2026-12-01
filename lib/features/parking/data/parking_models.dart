enum ParkingVehicleType {
  twoWheeler,
  fourWheeler;

  String get label => switch (this) {
        ParkingVehicleType.twoWheeler => '2 Wheeler',
        ParkingVehicleType.fourWheeler => '4 Wheeler',
      };

  static ParkingVehicleType? fromJson(Object? value) {
    return switch (value) {
      null => null,
      '2_WHEELER' => ParkingVehicleType.twoWheeler,
      '4_WHEELER' => ParkingVehicleType.fourWheeler,
      _ => throw FormatException('Unknown parking vehicle type: $value'),
    };
  }
}

class ResidentParkingAssignment {
  const ResidentParkingAssignment({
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
  final ParkingVehicleType? vehicleType;
  final String? stickerNo;
  final String? makeModel;
  final String? color;
  final String? rfid;
  final String? fromDate;
  final String? toDate;
  final String? comment;

  factory ResidentParkingAssignment.fromJson(Object? value) {
    final json = _requireObject(value, 'parking assignment');
    final fromDate = _optionalString(json, 'fromDate', 'parking assignment');
    final toDate = _optionalString(json, 'toDate', 'parking assignment');
    _validateOptionalDate(fromDate, 'fromDate', 'parking assignment');
    _validateOptionalDate(toDate, 'toDate', 'parking assignment');
    return ResidentParkingAssignment(
      id: _requireString(json, 'id', 'parking assignment'),
      unitId: _requireString(json, 'unitId', 'parking assignment'),
      unitLabel: _requireString(json, 'unitLabel', 'parking assignment'),
      memberName: _optionalString(json, 'memberName', 'parking assignment'),
      residentName: _optionalString(json, 'residentName', 'parking assignment'),
      vehicleNo: _optionalString(json, 'vehicleNo', 'parking assignment'),
      vehicleType: ParkingVehicleType.fromJson(json['vehicleType']),
      stickerNo: _optionalString(json, 'stickerNo', 'parking assignment'),
      makeModel: _optionalString(json, 'makeModel', 'parking assignment'),
      color: _optionalString(json, 'color', 'parking assignment'),
      rfid: _optionalString(json, 'rfid', 'parking assignment'),
      fromDate: fromDate,
      toDate: toDate,
      comment: _optionalString(json, 'comment', 'parking assignment'),
    );
  }
}

class ResidentParkingSlot {
  const ResidentParkingSlot({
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
  final ResidentParkingAssignment? assignment;

  factory ResidentParkingSlot.fromJson(Object? value) {
    final json = _requireObject(value, 'parking slot');
    final assignment = json['assignment'];
    if (assignment != null && assignment is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid "assignment" in parking slot; expected an object or null.',
      );
    }
    return ResidentParkingSlot(
      id: _requireString(json, 'id', 'parking slot'),
      floorId: _requireString(json, 'floorId', 'parking slot'),
      floorLabel: _optionalString(json, 'floorLabel', 'parking slot'),
      slotNo: _requireString(json, 'slotNo', 'parking slot'),
      comment: _optionalString(json, 'comment', 'parking slot'),
      assignment: assignment == null
          ? null
          : ResidentParkingAssignment.fromJson(assignment),
    );
  }
}

class ResidentParkingBike {
  const ResidentParkingBike({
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

  factory ResidentParkingBike.fromJson(Object? value) {
    final json = _requireObject(value, 'parking bike');
    return ResidentParkingBike(
      id: _requireString(json, 'id', 'parking bike'),
      floorId: _requireString(json, 'floorId', 'parking bike'),
      floorLabel: _optionalString(json, 'floorLabel', 'parking bike'),
      unitId: _requireString(json, 'unitId', 'parking bike'),
      unitLabel: _requireString(json, 'unitLabel', 'parking bike'),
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

class ResidentParkingData {
  const ResidentParkingData({required this.slots, required this.bikes});

  final List<ResidentParkingSlot> slots;
  final List<ResidentParkingBike> bikes;

  factory ResidentParkingData.fromJson(Object? value) {
    final json = _requireObject(value, 'resident parking data');
    final slots = json['slots'];
    final bikes = json['bikes'];
    if (slots is! List) {
      throw const FormatException(
        'Invalid "slots" in resident parking data; expected a list.',
      );
    }
    if (bikes is! List) {
      throw const FormatException(
        'Invalid "bikes" in resident parking data; expected a list.',
      );
    }
    return ResidentParkingData(
      slots: _parseList(slots, ResidentParkingSlot.fromJson, 'parking slot'),
      bikes: _parseList(bikes, ResidentParkingBike.fromJson, 'parking bike'),
    );
  }
}

enum ResidentParkingItemKind { slot, bike }

class ResidentParkingItem {
  const ResidentParkingItem({
    required this.id,
    required this.kind,
    required this.slotLabel,
    required this.registrationNumber,
    required this.vehicleType,
    required this.makeModel,
    required this.color,
    required this.ownerName,
    required this.rfid,
    required this.stickerNo,
    required this.isAssigned,
  });

  final String id;
  final ResidentParkingItemKind kind;
  final String slotLabel;
  final String registrationNumber;
  final ParkingVehicleType vehicleType;
  final String makeModel;
  final String color;
  final String ownerName;
  final String rfid;
  final String stickerNo;
  final bool isAssigned;

  factory ResidentParkingItem.fromSlot(ResidentParkingSlot slot) {
    final assignment = slot.assignment;
    final floorCode = _shortFloorLabel(slot.floorLabel);
    return ResidentParkingItem(
      id: slot.id,
      kind: ResidentParkingItemKind.slot,
      slotLabel: assignment == null
          ? 'Unassigned'
          : '${floorCode.isEmpty ? '' : '$floorCode · '}Slot ${slot.slotNo}',
      registrationNumber: _formatVehicleRegNo(assignment?.vehicleNo),
      vehicleType: assignment?.vehicleType == ParkingVehicleType.twoWheeler
          ? ParkingVehicleType.twoWheeler
          : ParkingVehicleType.fourWheeler,
      makeModel: assignment?.makeModel ?? '—',
      color: assignment?.color ?? '—',
      ownerName: assignment?.memberName ?? assignment?.residentName ?? '—',
      rfid: assignment?.rfid ?? '—',
      stickerNo: assignment?.stickerNo ?? '—',
      isAssigned: assignment != null,
    );
  }

  factory ResidentParkingItem.fromBike(ResidentParkingBike bike) {
    final floorCode = _shortFloorLabel(bike.floorLabel);
    return ResidentParkingItem(
      id: bike.id,
      kind: ResidentParkingItemKind.bike,
      slotLabel: floorCode.isEmpty ? '—' : floorCode,
      registrationNumber: _formatVehicleRegNo(bike.vehicleNo),
      vehicleType: ParkingVehicleType.twoWheeler,
      makeModel: bike.makeModel ?? '—',
      color: bike.color ?? '—',
      ownerName: bike.memberName ?? '—',
      rfid: bike.rfid ?? '—',
      stickerNo: bike.stickerNo ?? '—',
      isAssigned: true,
    );
  }

  static String _shortFloorLabel(String? label) {
    if (label == null) return '';
    return label
        .replaceFirst(RegExp(r'^Basement\s+', caseSensitive: false), 'B')
        .replaceFirst(
          RegExp(r'^Parking Floor\s+', caseSensitive: false),
          'P',
        )
        .replaceFirst(
          RegExp(r'^Ground Floor$', caseSensitive: false),
          'G',
        )
        .replaceFirst(RegExp(r'^Ground$', caseSensitive: false), 'G');
  }

  static String _formatVehicleRegNo(String? value) {
    if (value == null || value.isEmpty) return '—';
    final cleaned = value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    final standard =
        RegExp(r'^([A-Z]{2})(\d{2})([A-Z]{2})(\d{4})$').firstMatch(cleaned);
    if (standard != null) {
      return '${standard[1]} ${standard[2]} ${standard[3]} ${standard[4]}';
    }
    final older = RegExp(r'^([A-Z]{2})(\d{1,2})([A-Z]{1,3})(\d{1,4})$')
        .firstMatch(cleaned);
    if (older != null) {
      return '${older[1]} ${older[2]} ${older[3]} ${older[4]}';
    }
    return value;
  }
}

List<T> _parseList<T>(
  List<dynamic> values,
  T Function(Object?) parse,
  String context,
) {
  final results = <T>[];
  for (var index = 0; index < values.length; index++) {
    try {
      results.add(parse(values[index]));
    } on FormatException catch (error) {
      throw FormatException(
        'Invalid $context at item ${index + 1}: ${error.message}',
      );
    }
  }
  return results;
}

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requireString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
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
      'Invalid "$key" in $context; expected a string or null.');
}

void _validateOptionalDate(String? value, String key, String context) {
  if (value != null && DateTime.tryParse(value) == null) {
    throw FormatException('Invalid "$key" in $context.');
  }
}
