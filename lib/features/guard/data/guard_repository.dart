import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';

class GuardException implements Exception {
  const GuardException(this.message, {this.shiftExpired = false});

  final String message;
  final bool shiftExpired;

  @override
  String toString() => message;
}

class GuardShiftSession {
  const GuardShiftSession({
    required this.token,
    required this.staffId,
    required this.name,
    required this.designation,
    required this.department,
    this.profileKey,
    this.gateId,
  });

  final String token;
  final String staffId;
  final String name;
  final String? designation;
  final String? department;
  final String? profileKey;
  final String? gateId;

  GuardShiftSession withGateId(String value) => GuardShiftSession(
        token: token,
        staffId: staffId,
        name: name,
        designation: designation,
        department: department,
        profileKey: profileKey,
        gateId: value,
      );

  factory GuardShiftSession.fromJson(Object? value) {
    final json = _object(value, 'guard shift');
    return GuardShiftSession(
      token: _requiredString(json, 'token', 'guard shift'),
      staffId: _requiredString(json, 'staffId', 'guard shift'),
      name: _requiredString(json, 'name', 'guard shift'),
      designation: _optionalString(json, 'designation', 'guard shift'),
      department: _optionalString(json, 'department', 'guard shift'),
      profileKey: _optionalString(json, 'profileKey', 'guard shift'),
      gateId: _optionalString(json, 'gateId', 'guard shift'),
    );
  }

  Map<String, Object?> toJson() => {
        'token': token,
        'staffId': staffId,
        'name': name,
        'designation': designation,
        'department': department,
        'profileKey': profileKey,
        'gateId': gateId,
      };
}

abstract interface class GuardShiftStore {
  Future<GuardShiftSession?> read();
  Future<void> save(GuardShiftSession session);
  Future<void> setGateId(String gateId);
  Future<void> clear();
}

class SecureGuardShiftStore implements GuardShiftStore {
  SecureGuardShiftStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'jp_guard_shift_session';
  final FlutterSecureStorage _storage;

  @override
  Future<GuardShiftSession?> read() async {
    try {
      final value = await _storage.read(key: _key);
      if (value == null) return null;
      return GuardShiftSession.fromJson(jsonDecode(value));
    } on PlatformException {
      throw const GuardException('Could not read the secure guard shift.');
    } on FormatException {
      await clear();
      throw const GuardException(
        'Saved guard shift data is invalid. Unlock your shift again.',
      );
    }
  }

  @override
  Future<void> save(GuardShiftSession session) async {
    try {
      await _storage.write(key: _key, value: jsonEncode(session.toJson()));
    } on PlatformException {
      throw const GuardException('Could not securely save the guard shift.');
    }
  }

  @override
  Future<void> setGateId(String gateId) async {
    final session = await read();
    if (session != null) await save(session.withGateId(gateId));
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      throw const GuardException('Could not securely end the guard shift.');
    }
  }
}

class GuardGate {
  const GuardGate({
    required this.id,
    required this.name,
    required this.forEntry,
    required this.forExit,
  });

  final String id;
  final String name;
  final bool forEntry;
  final bool forExit;

  factory GuardGate.fromJson(Object? value) {
    final json = _object(value, 'gate');
    return GuardGate(
      id: _requiredString(json, 'id', 'gate'),
      name: _requiredString(json, 'name', 'gate'),
      forEntry: _requiredBool(json, 'forEntry', 'gate'),
      forExit: _requiredBool(json, 'forExit', 'gate'),
    );
  }
}

class GuardUnit {
  const GuardUnit({
    required this.id,
    required this.number,
    required this.blockName,
    required this.displayName,
    required this.category,
  });

  final String id;
  final String number;
  final String? blockName;
  final String? displayName;
  final String? category;

  bool get isDisplayable {
    final unitCategory = category?.trim().toUpperCase() ?? '';
    final block = blockName?.trim() ?? '';
    final unitNumber = number.trim().replaceFirst(RegExp(r'^[\s—–.\-·]+'), '');
    if (unitCategory == 'PARKING' || unitCategory == 'BASEMENT') return false;
    if (RegExp(r'^[PB]\d+', caseSensitive: false).hasMatch(block) ||
        RegExp(r'^(parking|basement)', caseSensitive: false).hasMatch(block)) {
      return false;
    }
    return !RegExp(
      r'^([PB]\d+[\s\-_]|[PB]\d+$|parking|basement)',
      caseSensitive: false,
    ).hasMatch(unitNumber);
  }

  String get label {
    final alias = displayName?.trim() ?? '';
    if (alias.isNotEmpty) return alias;
    final unitCategory = category?.trim().toUpperCase() ?? '';
    var unitNumber =
        number.trim().replaceFirst(RegExp(r'^[\s—–.·-]+'), '').trim();
    if (unitCategory == 'SHOP') {
      unitNumber = unitNumber
          .replaceFirst(RegExp(r'^shop[\s—–.·-]*', caseSensitive: false), '')
          .trim();
      return unitNumber.isEmpty ? 'Shop' : 'Shop-$unitNumber';
    }
    if (unitCategory == 'OFFICE') {
      unitNumber = unitNumber
          .replaceFirst(RegExp(r'^office[\s—–.·-]*', caseSensitive: false), '')
          .trim();
      return unitNumber.isEmpty ? 'Office' : 'Office-$unitNumber';
    }
    unitNumber = unitNumber.replaceFirst(RegExp(r'^[A-Za-z][\s—–.·-]+'), '');
    final block = (blockName ?? '')
        .trim()
        .replaceFirst(RegExp(r'^(block|wing)\s+', caseSensitive: false), '')
        .trim();
    return block.isNotEmpty && block != '—' ? '$block-$unitNumber' : unitNumber;
  }

  factory GuardUnit.fromJson(Object? value) {
    final json = _object(value, 'unit');
    final displayName = _optionalString(json, 'displayName', 'unit');
    final blockName = _optionalString(json, 'blockName', 'unit');
    final number = _requiredString(json, 'number', 'unit');
    return GuardUnit(
      id: _requiredString(json, 'id', 'unit'),
      number: number,
      blockName: blockName,
      displayName: displayName,
      category: _optionalString(json, 'unitCategory', 'unit'),
    );
  }
}

class GuardEntryReason {
  const GuardEntryReason({
    required this.id,
    required this.name,
    required this.durationMinutes,
  });

  final String id;
  final String name;
  final int durationMinutes;

  factory GuardEntryReason.fromJson(Object? value) {
    final json = _object(value, 'visitor entry reason');
    return GuardEntryReason(
      id: _requiredString(json, 'id', 'visitor entry reason'),
      name: _requiredString(json, 'name', 'visitor entry reason'),
      durationMinutes:
          _requiredInt(json, 'durationMinutes', 'visitor entry reason'),
    );
  }
}

class GuardStaffPresence {
  const GuardStaffPresence({
    required this.id,
    required this.name,
    required this.staffType,
    required this.isInside,
    required this.designation,
    required this.unitNumber,
    required this.unitNumbers,
    required this.phone,
    required this.code,
    required this.status,
  });

  final String id;
  final String name;
  final String staffType;
  final bool isInside;
  final String? designation;
  final String? unitNumber;
  final List<String> unitNumbers;
  final String? phone;
  final String code;
  final String status;

  factory GuardStaffPresence.fromJson(Object? value) {
    final json = _object(value, 'staff attendance');
    return GuardStaffPresence(
      id: _requiredString(json, 'id', 'staff attendance'),
      name: _requiredString(json, 'name', 'staff attendance'),
      staffType: _requiredString(json, 'staffType', 'staff attendance'),
      isInside: _requiredBool(json, 'isInside', 'staff attendance'),
      designation: _optionalString(json, 'designation', 'staff attendance'),
      unitNumber: _optionalString(json, 'unitNumber', 'staff attendance'),
      unitNumbers: _requiredStringList(json, 'unitNumbers', 'staff attendance'),
      phone: _optionalString(json, 'phone', 'staff attendance'),
      code: _requiredString(json, 'code', 'staff attendance'),
      status: _requiredString(json, 'status', 'staff attendance'),
    );
  }
}

class GuardVehicle {
  const GuardVehicle({
    required this.id,
    required this.ownerName,
    required this.residentType,
    required this.phone,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.vehicleColor,
    required this.vehicleModel,
    required this.unitLabel,
    required this.parkingFloor,
    required this.slotNumber,
  });

  final String id;
  final String ownerName;
  final String residentType;
  final String? phone;
  final String vehicleNumber;
  final String vehicleType;
  final String? vehicleColor;
  final String? vehicleModel;
  final String unitLabel;
  final String? parkingFloor;
  final String? slotNumber;

  factory GuardVehicle.fromJson(Object? value) {
    final json = _object(value, 'vehicle');
    return GuardVehicle(
      id: _requiredString(json, 'id', 'vehicle'),
      ownerName: _requiredString(json, 'ownerName', 'vehicle'),
      residentType: _requiredString(json, 'residentType', 'vehicle'),
      phone: _optionalString(json, 'phone', 'vehicle'),
      vehicleNumber: _requiredString(json, 'vehicleNumber', 'vehicle'),
      vehicleType: _requiredString(json, 'vehicleType', 'vehicle'),
      vehicleColor: _optionalString(json, 'vehicleColor', 'vehicle'),
      vehicleModel: _optionalString(json, 'vehicleModel', 'vehicle'),
      unitLabel: _requiredString(json, 'unitLabel', 'vehicle'),
      parkingFloor: _optionalString(json, 'parkingFloor', 'vehicle'),
      slotNumber: _optionalString(json, 'slotNumber', 'vehicle'),
    );
  }
}

class GuardPatrolCheckpoint {
  const GuardPatrolCheckpoint({
    required this.id,
    required this.name,
    required this.isActive,
  });

  final String id;
  final String name;
  final bool isActive;

  factory GuardPatrolCheckpoint.fromJson(Object? value) {
    final json = _object(value, 'patrol checkpoint');
    return GuardPatrolCheckpoint(
      id: _requiredString(json, 'id', 'patrol checkpoint'),
      name: _requiredString(json, 'name', 'patrol checkpoint'),
      isActive: _requiredBool(json, 'isActive', 'patrol checkpoint'),
    );
  }
}

class GuardPatrolScan {
  const GuardPatrolScan({
    required this.id,
    required this.guardName,
    required this.checkpointId,
    required this.checkpointName,
    required this.scannedAt,
    required this.locationMismatch,
  });

  final String id;
  final String guardName;
  final String checkpointId;
  final String checkpointName;
  final String scannedAt;
  final bool locationMismatch;

  factory GuardPatrolScan.fromJson(Object? value) {
    final json = _object(value, 'patrol scan');
    return GuardPatrolScan(
      id: _requiredString(json, 'id', 'patrol scan'),
      guardName: _requiredString(json, 'guardName', 'patrol scan'),
      checkpointId: _requiredString(json, 'checkpointId', 'patrol scan'),
      checkpointName: _requiredString(json, 'checkpointName', 'patrol scan'),
      scannedAt: _requiredString(json, 'scannedAt', 'patrol scan'),
      locationMismatch: _requiredBool(json, 'locationMismatch', 'patrol scan'),
    );
  }
}

class GuardMoveInOutRequest {
  const GuardMoveInOutRequest({
    required this.id,
    required this.name,
    required this.phone,
    required this.blockName,
    required this.unitNumber,
    required this.ownerOrTenant,
    required this.moveInDate,
    required this.moveTime,
    required this.requestType,
    required this.trackerStatus,
    required this.scheduledMoveInAt,
    required this.gateActionStatus,
  });

  final String id;
  final String name;
  final String phone;
  final String blockName;
  final String unitNumber;
  final String ownerOrTenant;
  final String moveInDate;
  final String? moveTime;
  final String requestType;
  final String? trackerStatus;
  final String? scheduledMoveInAt;
  final String gateActionStatus;

  factory GuardMoveInOutRequest.fromJson(Object? value) {
    final json = _object(value, 'move-in/out request');
    final requestType = _requiredString(
      json,
      'requestType',
      'move-in/out request',
    );
    if (requestType != 'IN' && requestType != 'OUT') {
      throw const FormatException('Invalid move-in/out request type.');
    }
    final gateActionStatus = _requiredString(
      json,
      'gateActionStatus',
      'move-in/out request',
    );
    if (!const {'PENDING', 'IN_PROGRESS', 'COMPLETED'}
        .contains(gateActionStatus)) {
      throw const FormatException('Invalid move-in/out gate action status.');
    }
    return GuardMoveInOutRequest(
      id: _requiredString(json, 'id', 'move-in/out request'),
      name: _requiredString(json, 'name', 'move-in/out request'),
      phone: _requiredString(json, 'phone', 'move-in/out request'),
      blockName: _requiredString(json, 'blockName', 'move-in/out request'),
      unitNumber: _requiredString(json, 'unitNumber', 'move-in/out request'),
      ownerOrTenant:
          _requiredString(json, 'ownerOrTenant', 'move-in/out request'),
      moveInDate: _requiredString(json, 'moveInDate', 'move-in/out request'),
      moveTime: _optionalString(json, 'moveTime', 'move-in/out request'),
      requestType: requestType,
      trackerStatus:
          _optionalString(json, 'trackerStatus', 'move-in/out request'),
      scheduledMoveInAt:
          _optionalString(json, 'scheduledMoveInAt', 'move-in/out request'),
      gateActionStatus: gateActionStatus,
    );
  }
}

class GuardVehiclesData {
  const GuardVehiclesData({required this.stats, required this.vehicles});

  final Map<String, int> stats;
  final List<GuardVehicle> vehicles;

  factory GuardVehiclesData.fromJson(Object? value) {
    final json = _object(value, 'vehicles response');
    final rawStats = _object(json['stats'], 'vehicle stats');
    final rawVehicles = _list(json['vehicles'], 'vehicles');
    final stats = <String, int>{
      for (final entry in rawStats.entries)
        entry.key: _integer(entry.value, 'vehicle stats.${entry.key}'),
    };
    return GuardVehiclesData(
      stats: Map.unmodifiable(stats),
      vehicles: rawVehicles.map(GuardVehicle.fromJson).toList(growable: false),
    );
  }
}

class GuardDirectoryResident {
  const GuardDirectoryResident({
    required this.membershipId,
    required this.name,
    required this.phone,
    required this.unitId,
    required this.unitLabel,
    required this.intercom,
    required this.type,
  });

  final String membershipId;
  final String name;
  final String? phone;
  final String unitId;
  final String unitLabel;
  final String? intercom;
  final String type;

  factory GuardDirectoryResident.fromJson(Object? value) {
    final json = _object(value, 'directory resident');
    return GuardDirectoryResident(
      membershipId: _requiredString(json, 'membershipId', 'directory resident'),
      name: _requiredString(json, 'name', 'directory resident'),
      phone: _optionalString(json, 'phone', 'directory resident'),
      unitId: _requiredString(json, 'unitId', 'directory resident'),
      unitLabel: _requiredString(json, 'unitLabel', 'directory resident'),
      intercom: _optionalString(json, 'intercom', 'directory resident'),
      type: _requiredString(json, 'type', 'directory resident'),
    );
  }
}

class GuardDirectoryNote {
  const GuardDirectoryNote({
    required this.id,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String note;
  final String createdAt;

  factory GuardDirectoryNote.fromJson(Object? value) {
    final json = _object(value, 'directory note');
    return GuardDirectoryNote(
      id: _requiredString(json, 'id', 'directory note'),
      note: _requiredString(json, 'note', 'directory note'),
      createdAt: _requiredString(json, 'createdAt', 'directory note'),
    );
  }
}

class GuardVisitor {
  const GuardVisitor({
    required this.id,
    required this.name,
    required this.mobileNumber,
    required this.unitLabel,
    required this.vehicleNumber,
    required this.entryReasonName,
    required this.purpose,
    required this.subPurpose,
    required this.note,
    required this.approvalStatus,
    required this.createdAt,
    required this.arrivedAt,
    required this.checkedInAt,
    required this.checkedOutAt,
    required this.createdByName,
    required this.approvedByName,
    required this.photoUrl,
    required this.overdue,
  });

  final String id;
  final String name;
  final String mobileNumber;
  final String unitLabel;
  final String? vehicleNumber;
  final String? entryReasonName;
  final String? purpose;
  final String? subPurpose;
  final String? note;
  final String approvalStatus;
  final String? createdAt;
  final String? arrivedAt;
  final String? checkedInAt;
  final String? checkedOutAt;
  final String? createdByName;
  final String? approvedByName;
  final String? photoUrl;
  final bool overdue;

  factory GuardVisitor.fromJson(Object? value) {
    final json = _object(value, 'visitor');
    return GuardVisitor(
      id: _requiredString(json, 'id', 'visitor'),
      name: _requiredString(json, 'name', 'visitor'),
      mobileNumber: _requiredString(json, 'mobileNumber', 'visitor'),
      unitLabel: _requiredString(json, 'unitLabel', 'visitor'),
      vehicleNumber: _optionalString(json, 'vehicleNumber', 'visitor'),
      entryReasonName: _optionalString(json, 'entryReasonName', 'visitor'),
      purpose: _optionalString(json, 'purpose', 'visitor'),
      subPurpose: _optionalString(json, 'subPurpose', 'visitor'),
      note: _optionalString(json, 'note', 'visitor'),
      approvalStatus: _requiredString(json, 'approvalStatus', 'visitor'),
      createdAt: _optionalString(json, 'createdAt', 'visitor'),
      arrivedAt: _optionalString(json, 'arrivedAt', 'visitor'),
      checkedInAt: _optionalString(json, 'checkedInAt', 'visitor'),
      checkedOutAt: _optionalString(json, 'checkedOutAt', 'visitor'),
      createdByName: _optionalString(json, 'createdByName', 'visitor'),
      approvedByName: _optionalString(json, 'approvedByName', 'visitor'),
      photoUrl: _optionalString(json, 'photoUrl', 'visitor'),
      overdue: _requiredBool(json, 'overdue', 'visitor'),
    );
  }
}

class GuardVisitorLookup {
  const GuardVisitorLookup({
    required this.id,
    required this.visitorCode,
    required this.unitId,
    required this.unitLabel,
    required this.visitorName,
    required this.countryCode,
    required this.mobileNumber,
    required this.numberOfGuests,
    required this.vehicleNumber,
    required this.purpose,
    required this.subPurpose,
    required this.notes,
    required this.source,
    required this.expectedVisitorId,
  });

  final String id;
  final String? visitorCode;
  final String unitId;
  final String unitLabel;
  final String visitorName;
  final String countryCode;
  final String mobileNumber;
  final int numberOfGuests;
  final String? vehicleNumber;
  final String purpose;
  final String? subPurpose;
  final String? notes;
  final String source;
  final String? expectedVisitorId;

  factory GuardVisitorLookup.fromJson(Object? value) {
    final json = _object(value, 'visitor lookup');
    final source = _requiredString(json, 'source', 'visitor lookup');
    final mobileNumber = json['mobileNumber'];
    if (mobileNumber is! String) {
      throw const FormatException(
        'Invalid "mobileNumber" in visitor lookup.',
      );
    }
    final purpose = json['purpose'];
    if (purpose is! String) {
      throw const FormatException('Invalid "purpose" in visitor lookup.');
    }
    if (source != 'PRE_APPROVED' && source != 'HISTORY') {
      throw const FormatException('Invalid source in visitor lookup.');
    }
    final expectedVisitorId =
        _optionalString(json, 'expectedVisitorId', 'visitor lookup');
    if (source == 'PRE_APPROVED' && expectedVisitorId == null) {
      throw const FormatException(
        'Missing expected visitor ID for pre-approved visitor lookup.',
      );
    }
    return GuardVisitorLookup(
      id: _requiredString(json, 'id', 'visitor lookup'),
      visitorCode: _optionalString(json, 'visitorCode', 'visitor lookup'),
      unitId: _requiredString(json, 'unitId', 'visitor lookup'),
      unitLabel: _requiredString(json, 'unitLabel', 'visitor lookup'),
      visitorName: _requiredString(json, 'visitorName', 'visitor lookup'),
      countryCode: _requiredString(json, 'countryCode', 'visitor lookup'),
      mobileNumber: mobileNumber,
      numberOfGuests: _requiredInt(json, 'numberOfGuests', 'visitor lookup'),
      vehicleNumber: _optionalString(json, 'vehicleNumber', 'visitor lookup'),
      purpose: purpose,
      subPurpose: _optionalString(json, 'subPurpose', 'visitor lookup'),
      notes: _optionalString(json, 'notes', 'visitor lookup'),
      source: source,
      expectedVisitorId: expectedVisitorId,
    );
  }
}

class GuardUpcomingVisitor {
  const GuardUpcomingVisitor({
    required this.id,
    required this.unitId,
    required this.unitLabel,
    required this.expectedName,
    required this.phone,
    required this.purpose,
    required this.expectedDate,
    required this.expectedTime,
    required this.vehicleNumber,
    required this.notes,
    required this.visitorCode,
    required this.guestCount,
    required this.subPurpose,
  });

  final String id;
  final String unitId;
  final String unitLabel;
  final String expectedName;
  final String? phone;
  final String? purpose;
  final String? expectedDate;
  final String? expectedTime;
  final String? vehicleNumber;
  final String? notes;
  final String? visitorCode;
  final int? guestCount;
  final String? subPurpose;

  factory GuardUpcomingVisitor.fromJson(Object? value) {
    final json = _object(value, 'upcoming visitor');
    final arrivalAt =
        _optionalString(json, 'expectedArrivalAt', 'upcoming visitor');
    final rawExpectedDate =
        _optionalString(json, 'expectedDate', 'upcoming visitor');
    final rawGuestCount = json['numberOfGuests'];
    return GuardUpcomingVisitor(
      id: _requiredString(json, 'id', 'upcoming visitor'),
      unitId: _requiredString(json, 'unitId', 'upcoming visitor'),
      unitLabel: _requiredString(json, 'unitLabel', 'upcoming visitor'),
      expectedName: _requiredString(json, 'name', 'upcoming visitor'),
      phone: _optionalString(json, 'phone', 'upcoming visitor'),
      purpose: _optionalString(json, 'purpose', 'upcoming visitor'),
      expectedDate: rawExpectedDate ?? arrivalAt?.substring(0, 10),
      expectedTime: arrivalAt != null && arrivalAt.length >= 16
          ? arrivalAt.substring(11, 16)
          : null,
      vehicleNumber: _optionalString(json, 'vehicleNumber', 'upcoming visitor'),
      notes: _optionalString(json, 'notes', 'upcoming visitor'),
      visitorCode: _optionalString(json, 'visitorCode', 'upcoming visitor'),
      guestCount: rawGuestCount == null
          ? null
          : _integer(rawGuestCount, 'upcoming visitor.numberOfGuests'),
      subPurpose: _optionalString(json, 'subPurpose', 'upcoming visitor'),
    );
  }
}

class GuardRepository {
  GuardRepository({
    AuthSessionStore? sessionStore,
    GuardShiftStore? shiftStore,
    http.Client? client,
    http.Client? uploadClient,
    Uri? baseUrl,
  })  : _sessionStore = sessionStore ?? SecureAuthSessionStore(),
        _shiftStore = shiftStore ?? SecureGuardShiftStore(),
        _client = client ?? http.Client(),
        _ownsClient = client == null,
        _uploadClient = uploadClient ?? http.Client(),
        _ownsUploadClient = uploadClient == null,
        _baseUrl = baseUrl ?? Uri.parse(ApiConfig.baseUrl);

  final AuthSessionStore _sessionStore;
  final GuardShiftStore _shiftStore;
  final http.Client _client;
  final bool _ownsClient;
  final http.Client _uploadClient;
  final bool _ownsUploadClient;
  final Uri _baseUrl;
  void Function(String message)? _onShiftExpired;
  bool _requiresShift = true;

  void setOnShiftExpired(void Function(String message) callback) {
    _onShiftExpired = callback;
  }

  void setShiftRequired(bool required) {
    _requiresShift = required;
  }

  void close() {
    if (_ownsClient) _client.close();
    if (_ownsUploadClient) _uploadClient.close();
  }

  Future<GuardShiftSession?> loadShift() => _shiftStore.read();

  Future<String> loadCurrentGuardName() async {
    final response = await _request('GET', 'auth/me', includeShift: false);
    try {
      final user = _object(response, 'current guard');
      final name = _requiredString(user, 'name', 'current guard').trim();
      if (name.isEmpty) {
        throw const FormatException('Guard name cannot be empty.');
      }
      return name;
    } on FormatException catch (error) {
      throw GuardException('Invalid current guard response: ${error.message}');
    }
  }

  Future<void> endShift() => _shiftStore.clear();

  Future<void> saveGateId(String gateId) => _shiftStore.setGateId(gateId);

  Future<GuardShiftSession> unlockShift(
    String passcode, {
    String? gateId,
  }) async {
    if (!RegExp(r'^\d{6}$').hasMatch(passcode)) {
      throw const GuardException('Enter your 6-digit guard passcode.');
    }
    final response = await _request(
      'POST',
      'gatekeeper/guard-auth/verify',
      body: {'passcode': passcode},
      includeShift: false,
    );
    final json = _object(response, 'guard unlock response');
    final staff = _object(json['staffMember'], 'guard staff member');
    final AuthSession? session;
    try {
      session = await _sessionStore.read();
    } on AuthException catch (error) {
      throw GuardException(error.message);
    }
    if (session == null || session.profile.role != 'GUARD') {
      throw const GuardException(
        'Sign in with a Security profile to access Gatekeeper.',
      );
    }
    final shift = GuardShiftSession(
      token: _requiredString(json, 'guardShiftToken', 'guard unlock response'),
      staffId: _requiredString(staff, 'id', 'guard staff member'),
      name: _requiredString(staff, 'name', 'guard staff member'),
      designation: _optionalString(staff, 'designation', 'guard staff member'),
      department: _optionalString(staff, 'department', 'guard staff member'),
      profileKey: session.profile.key,
      gateId: gateId,
    );
    await _shiftStore.save(shift);
    return shift;
  }

  Future<List<GuardGate>> loadGates({bool includeShift = true}) => _loadList(
        'gatekeeper/gates',
        GuardGate.fromJson,
        includeShift: includeShift,
      );

  Future<List<GuardUnit>> loadUnits() async {
    final values = await _request('GET', 'units');
    return _listFromEnvelope(values, 'units')
        .map(GuardUnit.fromJson)
        .toList(growable: false);
  }

  Future<List<GuardVisitorLookup>> lookupVisitors(String query) async {
    final encodedQuery = Uri.encodeQueryComponent(query.trim());
    final values = await _request(
      'GET',
      'gatekeeper/visitors/lookup?q=$encodedQuery',
    );
    return _listFromEnvelope(values, 'visitor lookup')
        .map(GuardVisitorLookup.fromJson)
        .toList(growable: false);
  }

  Future<List<GuardEntryReason>> loadEntryReasons() =>
      _loadList('gatekeeper/visitor-entry-reasons', GuardEntryReason.fromJson);

  Future<List<GuardStaffPresence>> loadStaffPresence() =>
      _loadList('gatekeeper/staff', GuardStaffPresence.fromJson);

  Future<void> checkInStaff(String staffId, {String? gateId}) async {
    await _request(
      'POST',
      'gatekeeper/staff/$staffId/check-in',
      body: {'gateId': gateId},
    );
  }

  Future<void> checkOutStaff(String staffId) async {
    await _request('POST', 'gatekeeper/staff/$staffId/check-out');
  }

  Future<GuardVehiclesData> loadVehicles() async =>
      GuardVehiclesData.fromJson(await _request('GET', 'gatekeeper/vehicles'));

  Future<List<GuardPatrolCheckpoint>> loadPatrolCheckpoints() => _loadList(
        'gatekeeper/patrol-checkpoints',
        GuardPatrolCheckpoint.fromJson,
      );

  Future<String> recordPatrolScan({
    required String checkpointId,
    double? scanLatitude,
    double? scanLongitude,
  }) async {
    final response = await _request(
      'POST',
      'gatekeeper/patrol/scan',
      body: {
        'checkpointId': checkpointId,
        if (scanLatitude != null) 'scanLatitude': scanLatitude,
        if (scanLongitude != null) 'scanLongitude': scanLongitude,
      },
    );
    try {
      final scan = _object(response, 'patrol scan response');
      return _requiredString(scan, 'scannedAt', 'patrol scan response');
    } on FormatException catch (error) {
      throw GuardException('Invalid patrol scan response: ${error.message}');
    }
  }

  Future<List<GuardPatrolScan>> loadRecentPatrolScans({
    int hours = 12,
  }) =>
      _loadList(
        'gatekeeper/patrol/scans/recent?hours=$hours',
        GuardPatrolScan.fromJson,
      );

  Future<List<GuardMoveInOutRequest>> loadMoveInOutRequests() => _loadList(
        'gatekeeper/guard/move-in-out',
        GuardMoveInOutRequest.fromJson,
      );

  Future<void> startMoveInOutGateAction(String id) async {
    await _request(
      'POST',
      'gatekeeper/move-in/$id/gate-start',
      body: const {},
    );
  }

  Future<void> completeMoveInOutGateAction(String id) async {
    await _request(
      'POST',
      'gatekeeper/move-in/$id/gate-complete',
      body: const {},
    );
  }

  Future<List<GuardDirectoryResident>> loadDirectory({String? search}) =>
      _loadList(
        'gatekeeper/directory${search?.trim().isNotEmpty == true ? '?search=${Uri.encodeQueryComponent(search!.trim())}' : ''}',
        GuardDirectoryResident.fromJson,
      );

  Future<List<GuardDirectoryNote>> loadDirectoryNotes(String unitId) =>
      _loadList(
        'gatekeeper/directory/$unitId/notes',
        GuardDirectoryNote.fromJson,
      );

  Future<void> addDirectoryNote({
    required String unitId,
    required String membershipId,
    required String note,
  }) async {
    await _request(
      'POST',
      'gatekeeper/directory/notes',
      body: {
        'unitId': unitId,
        'membershipId': membershipId,
        'note': note,
      },
    );
  }

  Future<List<GuardVisitor>> loadPendingVisitors() =>
      _loadList('gatekeeper/visitors/pending-approvals', GuardVisitor.fromJson);

  Future<List<GuardUpcomingVisitor>> loadUpcomingVisitors() => _loadList(
        'gatekeeper/visitors/upcoming',
        GuardUpcomingVisitor.fromJson,
      );

  Future<List<GuardVisitor>> loadVisitorsInside() =>
      _loadList('gatekeeper/visitors/checked-in', GuardVisitor.fromJson);

  Future<List<GuardVisitor>> loadCheckedOutVisitors() =>
      _loadList('gatekeeper/visitors/checked-out', GuardVisitor.fromJson);

  Future<GuardVisitor> checkInVisitor({
    required String unitId,
    required String name,
    required String mobileNumber,
    required String photoUrl,
    String? gateId,
    String? entryReasonId,
    String? purpose,
    String? subPurpose,
    String? vehicleNumber,
    String? note,
    int numberOfGuests = 1,
    String? visitorCode,
    String? expectedVisitorId,
  }) async {
    if (unitId.trim().isEmpty ||
        name.trim().isEmpty ||
        mobileNumber.trim().isEmpty) {
      throw const GuardException(
        'Select a resident unit and enter the visitor name and mobile number.',
      );
    }
    if (purpose == null || purpose.trim().isEmpty) {
      throw const GuardException('Select the purpose of visit.');
    }
    if (photoUrl.trim().isEmpty) {
      throw const GuardException('A visitor photo is required.');
    }
    if (numberOfGuests < 1) {
      throw const GuardException('The number of guests must be at least one.');
    }
    final response = await _request(
      'POST',
      'gatekeeper/visitors/check-in',
      body: {
        'unitId': unitId,
        'gateId': gateId,
        'entryReasonId': entryReasonId,
        'purpose': purpose,
        'subPurpose': subPurpose,
        'name': name.trim(),
        'mobileNumber': mobileNumber.trim(),
        'photoUrl': photoUrl.trim(),
        'vehicleNumber': vehicleNumber?.trim(),
        'note': note?.trim(),
        'numberOfGuests': numberOfGuests,
        'visitorCode': visitorCode,
        'expectedVisitorId': expectedVisitorId,
      },
    );
    return GuardVisitor.fromJson(response);
  }

  Future<void> checkOutVisitor(String visitorId) async {
    await _request(
      'POST',
      'gatekeeper/visitors/$visitorId/check-out',
      body: const {},
    );
  }

  Future<void> approveVisitor(String visitorId) async {
    await _request(
      'POST',
      'gatekeeper/visitors/$visitorId/approve',
      body: const {},
    );
  }

  Future<void> declineVisitor(String visitorId) async {
    await _request(
      'POST',
      'gatekeeper/visitors/$visitorId/cancel',
      body: const {},
    );
  }

  Future<String> uploadVisitorPhoto(XFile file) async {
    final name = file.name;
    final extensionIndex = name.lastIndexOf('.');
    final extension = extensionIndex < 0
        ? null
        : name.substring(extensionIndex + 1).toLowerCase();
    final mimeType = switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      _ => null,
    };
    if (mimeType == null) {
      throw const GuardException('Choose a JPG, PNG, WebP, or HEIC photo.');
    }
    final int size;
    try {
      size = await file.length();
    } on FileSystemException {
      throw const GuardException('Could not read the selected photo.');
    }
    if (size <= 0 || size > 10 * 1024 * 1024) {
      throw const GuardException('Visitor photos must be smaller than 10 MB.');
    }

    final signatureValue = await _request(
      'POST',
      'uploads/sign?folder=${Uri.encodeQueryComponent('haventria/gatekeeper/visitors')}',
      body: const {},
    );
    final signature = _object(signatureValue, 'upload signature');
    final cloudName =
        _requiredString(signature, 'cloudName', 'upload signature');
    final apiKey = _requiredString(signature, 'apiKey', 'upload signature');
    final timestamp = signature['timestamp'];
    if (timestamp is! num) {
      throw const GuardException('Invalid visitor photo upload signature.');
    }
    final signed = _requiredString(signature, 'signature', 'upload signature');
    final folder = _requiredString(signature, 'folder', 'upload signature');

    final request = http.MultipartRequest(
      'POST',
      Uri.https('api.cloudinary.com', '/v1_1/$cloudName/image/upload'),
    )
      ..fields.addAll({
        'api_key': apiKey,
        'timestamp': timestamp.toString(),
        'signature': signed,
        'folder': folder,
      })
      ..files.add(
        http.MultipartFile(
          'file',
          file.openRead(),
          size,
          filename: file.name,
        ),
      );
    try {
      final response = await _uploadClient
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 90));
      final decoded = _decode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GuardException(_message(decoded, response.statusCode));
      }
      final upload = _object(decoded, 'visitor photo upload');
      final url = _requiredString(upload, 'secure_url', 'visitor photo upload');
      if (Uri.tryParse(url)?.scheme != 'https') {
        throw const GuardException('Photo service returned an invalid URL.');
      }
      return url;
    } on TimeoutException {
      throw const GuardException(
        'Photo upload took too long. Check your connection and try again.',
      );
    } on SocketException {
      throw const GuardException('Could not connect to the photo service.');
    } on http.ClientException {
      throw const GuardException('Could not connect to the photo service.');
    } on FileSystemException {
      throw const GuardException('Could not read the selected photo.');
    }
  }

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem, {
    bool includeShift = true,
  }) async {
    final response = await _request(
      'GET',
      path,
      includeShift: includeShift,
    );
    final values = _listFromEnvelope(response, path);
    try {
      return values.map(parseItem).toList(growable: false);
    } on FormatException catch (error) {
      throw GuardException('Invalid $path response: ${error.message}');
    }
  }

  List<Object?> _listFromEnvelope(Object? value, String context) {
    if (value is List) return value.cast<Object?>();
    final json = _object(value, context);
    for (final key in const ['items', 'units', 'data']) {
      if (json[key] is List) return (json[key] as List).cast<Object?>();
    }
    throw GuardException('The server returned invalid $context data.');
  }

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool includeShift = true,
  }) async {
    late final AuthSession session;
    try {
      final current = await _sessionStore.read();
      if (current == null || current.profile.role != 'GUARD') {
        throw const GuardException(
          'Sign in with a Security profile to access Gatekeeper.',
        );
      }
      session = current;
    } on AuthException catch (error) {
      throw GuardException(error.message);
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer ${session.accessToken}',
    };
    if (session.profile.orgId != null) {
      headers['X-Org-Id'] = session.profile.orgId!;
    }
    if (session.profile.societyId != null) {
      headers['X-Society-Id'] = session.profile.societyId!;
    }
    if (includeShift && _requiresShift) {
      final shift = await _shiftStore.read();
      if (shift == null) {
        throw const GuardException('Unlock your guard shift to continue.');
      }
      headers['X-Guard-Token'] = shift.token;
      headers['X-Guard-Staff-Id'] = shift.staffId;
    }
    if (body != null) headers['Content-Type'] = 'application/json';

    late final http.Response response;
    try {
      final uri = ApiConfig.endpoint(path, baseUrl: _baseUrl);
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));
      response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const GuardException('Request timed out. Check your connection.');
    } on SocketException {
      throw const GuardException('Could not connect to Gatekeeper.');
    } on http.ClientException {
      throw const GuardException('Could not connect to Gatekeeper.');
    }

    final decoded = _decode(response.body);
    if (response.statusCode == 401 && includeShift && _requiresShift) {
      const message =
          'Your guard shift expired. Enter your passcode to unlock it again.';
      try {
        await _shiftStore.clear();
      } on GuardException {
        _onShiftExpired?.call(message);
        rethrow;
      }
      _onShiftExpired?.call(message);
      throw const GuardException(message, shiftExpired: true);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GuardException(_message(decoded, response.statusCode));
    }
    return decoded;
  }
}

Map<String, dynamic> _object(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requiredString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Invalid "$key" in $context.');
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid "$key" in $context.');
}

bool _requiredBool(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context.');
}

int _requiredInt(Map<String, dynamic> json, String key, String context) =>
    _integer(json[key], '$context.$key');

int _integer(Object? value, String context) {
  if (value is int) return value;
  if (value is num && value == value.toInt()) return value.toInt();
  throw FormatException('Invalid integer in $context.');
}

List<Object?> _list(Object? value, String context) {
  if (value is List) return value.cast<Object?>();
  throw FormatException('Expected a list for $context.');
}

List<String> _requiredStringList(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is List && value.every((item) => item is String)) {
    return value.cast<String>();
  }
  throw FormatException('Invalid "$key" in $context.');
}

Object? _decode(String body) {
  if (body.isEmpty) return null;
  try {
    return jsonDecode(body);
  } on FormatException {
    return body;
  }
}

String _message(Object? value, int statusCode) {
  if (value is Map<String, dynamic>) {
    final message = value['message'];
    if (message is String && message.trim().isNotEmpty) return message;
    if (message is List) {
      final messages = message.whereType<String>().toList(growable: false);
      if (messages.isNotEmpty) return messages.join('\n');
    }
  }
  return 'Gatekeeper request failed (HTTP $statusCode).';
}
