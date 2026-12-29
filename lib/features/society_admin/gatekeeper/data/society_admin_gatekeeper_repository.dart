import '../../data/society_admin_api.dart';

class SocietyGatekeeperVisitor {
  const SocietyGatekeeperVisitor({
    required this.id,
    required this.unitLabel,
    required this.entryReasonName,
    required this.purpose,
    required this.subPurpose,
    required this.name,
    required this.mobileNumber,
    required this.vehicleNumber,
    required this.status,
    required this.checkedInAt,
    required this.checkedOutAt,
    required this.overdue,
  });

  final String id;
  final String unitLabel;
  final String? entryReasonName;
  final String? purpose;
  final String? subPurpose;
  final String name;
  final String mobileNumber;
  final String? vehicleNumber;
  final String status;
  final String checkedInAt;
  final String? checkedOutAt;
  final bool overdue;

  factory SocietyGatekeeperVisitor.fromJson(Object? value) {
    final json = _requireObject(value, 'visitor entry');
    return SocietyGatekeeperVisitor(
      id: _requiredString(json, 'id', 'visitor entry'),
      unitLabel: _requiredString(json, 'unitLabel', 'visitor entry'),
      entryReasonName:
          _optionalString(json, 'entryReasonName', 'visitor entry'),
      purpose: _optionalString(json, 'purpose', 'visitor entry'),
      subPurpose: _optionalString(json, 'subPurpose', 'visitor entry'),
      name: _requiredString(json, 'name', 'visitor entry'),
      mobileNumber: _requiredString(json, 'mobileNumber', 'visitor entry'),
      vehicleNumber: _optionalString(json, 'vehicleNumber', 'visitor entry'),
      status: _requiredString(json, 'status', 'visitor entry'),
      checkedInAt: _requiredString(json, 'checkedInAt', 'visitor entry'),
      checkedOutAt: _optionalString(json, 'checkedOutAt', 'visitor entry'),
      overdue: _requiredBool(json, 'overdue', 'visitor entry'),
    );
  }
}

class SocietyGatekeeperMoveIn {
  const SocietyGatekeeperMoveIn({
    required this.id,
    required this.name,
    required this.blockName,
    required this.unitNumber,
    required this.moveInDate,
    required this.approved,
    required this.trackerStatus,
    required this.scheduledMoveInAt,
    required this.finalVerifiedAt,
    this.phone,
    this.email,
    this.ownerOrTenant,
    this.requestType,
    this.moveTime,
  });

  final String id;
  final String name;
  final String blockName;
  final String unitNumber;
  final String moveInDate;
  final bool approved;
  final String? trackerStatus;
  final String? scheduledMoveInAt;
  final String? finalVerifiedAt;
  final String? phone;
  final String? email;
  final String? ownerOrTenant;
  final String? requestType;
  final String? moveTime;

  factory SocietyGatekeeperMoveIn.fromJson(Object? value) {
    final json = _requireObject(value, 'move-in request');
    return SocietyGatekeeperMoveIn(
      id: _requiredString(json, 'id', 'move-in request'),
      name: _requiredString(json, 'name', 'move-in request'),
      blockName: _requiredString(json, 'blockName', 'move-in request'),
      unitNumber: _requiredString(json, 'unitNumber', 'move-in request'),
      moveInDate: _requiredString(json, 'moveInDate', 'move-in request'),
      approved: _requiredBool(json, 'approved', 'move-in request'),
      trackerStatus: _optionalString(json, 'trackerStatus', 'move-in request'),
      scheduledMoveInAt:
          _optionalString(json, 'scheduledMoveInAt', 'move-in request'),
      finalVerifiedAt:
          _optionalString(json, 'finalVerifiedAt', 'move-in request'),
      phone: _optionalString(json, 'phone', 'move-in request'),
      email: _optionalString(json, 'email', 'move-in request'),
      ownerOrTenant: _optionalString(json, 'ownerOrTenant', 'move-in request'),
      requestType: _optionalString(json, 'requestType', 'move-in request'),
      moveTime: _optionalString(json, 'moveTime', 'move-in request'),
    );
  }
}

class SocietyGatekeeperMoveInDetail {
  const SocietyGatekeeperMoveInDetail({
    required this.request,
    required this.documentsChecked,
    required this.checklistItems,
  });

  final SocietyGatekeeperMoveIn request;
  final bool documentsChecked;
  final List<String> checklistItems;

  factory SocietyGatekeeperMoveInDetail.fromJson(Object? value) {
    final json = _requireObject(value, 'move-in details');
    final rawChecklist = json['checklistItems'];
    if (rawChecklist is! List) {
      throw const FormatException(
        'Invalid "checklistItems" in move-in details; expected a list.',
      );
    }
    final checklistItems = <String>[];
    for (final item in rawChecklist) {
      final fields = _requireObject(item, 'move-in checklist item');
      final label = _requiredString(fields, 'label', 'move-in checklist item');
      final checked =
          _requiredBool(fields, 'checked', 'move-in checklist item');
      checklistItems.add('$label: ${checked ? 'Checked' : 'Not checked'}');
    }
    return SocietyGatekeeperMoveInDetail(
      request: SocietyGatekeeperMoveIn.fromJson(json['request']),
      documentsChecked:
          _requiredBool(json, 'documentsChecked', 'move-in details'),
      checklistItems: List.unmodifiable(checklistItems),
    );
  }
}

class SocietyGatekeeperMoveOut {
  const SocietyGatekeeperMoveOut({
    required this.unitId,
    required this.unitLabel,
    required this.primaryContactName,
    required this.billToPartyName,
    required this.hasDues,
    required this.allowed,
    required this.allowedAt,
    required this.movedOutAt,
    required this.nocStatus,
  });

  final String unitId;
  final String unitLabel;
  final String? primaryContactName;
  final String? billToPartyName;
  final bool hasDues;
  final bool allowed;
  final String? allowedAt;
  final String? movedOutAt;
  final String? nocStatus;

  factory SocietyGatekeeperMoveOut.fromJson(Object? value) {
    final json = _requireObject(value, 'move-out request');
    return SocietyGatekeeperMoveOut(
      unitId: _requiredString(json, 'unitId', 'move-out request'),
      unitLabel: _requiredString(json, 'unitLabel', 'move-out request'),
      primaryContactName:
          _optionalString(json, 'primaryContactName', 'move-out request'),
      billToPartyName:
          _optionalString(json, 'billToPartyName', 'move-out request'),
      hasDues: _requiredBool(json, 'hasDues', 'move-out request'),
      allowed: _requiredBool(json, 'allowed', 'move-out request'),
      allowedAt: _optionalString(json, 'allowedAt', 'move-out request'),
      movedOutAt: _optionalString(json, 'movedOutAt', 'move-out request'),
      nocStatus: _optionalString(json, 'nocStatus', 'move-out request'),
    );
  }
}

class SocietyGatekeeperMoveOutUser {
  const SocietyGatekeeperMoveOutUser({
    required this.name,
    required this.joinedOn,
    required this.status,
  });

  final String name;
  final String? joinedOn;
  final String status;

  factory SocietyGatekeeperMoveOutUser.fromJson(Object? value) {
    final json = _requireObject(value, 'move-out user');
    return SocietyGatekeeperMoveOutUser(
      name: _requiredString(json, 'name', 'move-out user'),
      joinedOn: _optionalString(json, 'joinedOn', 'move-out user'),
      status: _requiredString(json, 'status', 'move-out user'),
    );
  }
}

class SocietyGatekeeperIncident {
  const SocietyGatekeeperIncident({
    required this.id,
    required this.categoryId,
    required this.gateId,
    required this.description,
    required this.occurredAt,
  });

  final String id;
  final String categoryId;
  final String? gateId;
  final String description;
  final String occurredAt;

  factory SocietyGatekeeperIncident.fromJson(Object? value) {
    final json = _requireObject(value, 'incident');
    return SocietyGatekeeperIncident(
      id: _requiredString(json, 'id', 'incident'),
      categoryId: _requiredString(json, 'categoryId', 'incident'),
      gateId: _optionalString(json, 'gateId', 'incident'),
      description: _requiredString(json, 'description', 'incident'),
      occurredAt: _requiredString(json, 'occurredAt', 'incident'),
    );
  }
}

class SocietyGatekeeperPatrolReportRow {
  const SocietyGatekeeperPatrolReportRow({
    required this.checkpointId,
    required this.checkpointName,
    required this.date,
    required this.scannedAt,
    required this.guardName,
    required this.locationMismatch,
    required this.scanCount,
  });

  final String checkpointId;
  final String checkpointName;
  final String date;
  final String? scannedAt;
  final String? guardName;
  final bool? locationMismatch;
  final int scanCount;

  factory SocietyGatekeeperPatrolReportRow.fromJson(Object? value) {
    final json = _requireObject(value, 'patrol report row');
    final locationMismatch = switch (json['locationMismatch']) {
      null => null,
      bool value => value,
      _ => throw const FormatException(
          'Invalid "locationMismatch" in patrol report row.',
        ),
    };
    return SocietyGatekeeperPatrolReportRow(
      checkpointId: _requiredString(json, 'checkpointId', 'patrol report row'),
      checkpointName:
          _requiredString(json, 'checkpointName', 'patrol report row'),
      date: _requiredString(json, 'date', 'patrol report row'),
      scannedAt: _optionalString(json, 'scannedAt', 'patrol report row'),
      guardName: _optionalString(json, 'guardName', 'patrol report row'),
      locationMismatch: locationMismatch,
      scanCount: _requiredInt(json, 'scanCount', 'patrol report row'),
    );
  }
}

class SocietyGatekeeperPatrolScanDetail {
  const SocietyGatekeeperPatrolScanDetail({
    required this.id,
    required this.checkpointId,
    required this.checkpointName,
    required this.guardName,
    required this.scannedAt,
    required this.locationMismatch,
    required this.scanLatitude,
    required this.scanLongitude,
  });

  final String id;
  final String checkpointId;
  final String checkpointName;
  final String guardName;
  final String scannedAt;
  final bool locationMismatch;
  final double? scanLatitude;
  final double? scanLongitude;

  factory SocietyGatekeeperPatrolScanDetail.fromJson(Object? value) {
    final json = _requireObject(value, 'patrol scan detail');
    return SocietyGatekeeperPatrolScanDetail(
      id: _requiredString(json, 'id', 'patrol scan detail'),
      checkpointId: _requiredString(json, 'checkpointId', 'patrol scan detail'),
      checkpointName:
          _requiredString(json, 'checkpointName', 'patrol scan detail'),
      guardName: _requiredString(json, 'guardName', 'patrol scan detail'),
      scannedAt: _requiredString(json, 'scannedAt', 'patrol scan detail'),
      locationMismatch:
          _requiredBool(json, 'locationMismatch', 'patrol scan detail'),
      scanLatitude: _optionalDouble(json, 'scanLatitude', 'patrol scan detail'),
      scanLongitude:
          _optionalDouble(json, 'scanLongitude', 'patrol scan detail'),
    );
  }
}

class SocietyGatekeeperDailyCount {
  const SocietyGatekeeperDailyCount({
    required this.date,
    required this.count,
    required this.averageCount,
  });

  final String date;
  final int count;
  final int averageCount;

  factory SocietyGatekeeperDailyCount.fromJson(Object? value) {
    final json = _requireObject(value, 'usage daily count');
    return SocietyGatekeeperDailyCount(
      date: _requiredString(json, 'date', 'usage daily count'),
      count: _requiredInt(json, 'count', 'usage daily count'),
      averageCount: _requiredInt(json, 'averageCount', 'usage daily count'),
    );
  }
}

class SocietyGatekeeperWrongVisitorEntries {
  const SocietyGatekeeperWrongVisitorEntries({
    required this.wrongUnitCount,
    required this.noEntryAtGateCount,
    required this.total,
  });

  final int wrongUnitCount;
  final int noEntryAtGateCount;
  final int total;

  factory SocietyGatekeeperWrongVisitorEntries.fromJson(Object? value) {
    final json = _requireObject(value, 'wrong visitor entries');
    return SocietyGatekeeperWrongVisitorEntries(
      wrongUnitCount:
          _requiredInt(json, 'wrongUnitCount', 'wrong visitor entries'),
      noEntryAtGateCount:
          _requiredInt(json, 'noEntryAtGateCount', 'wrong visitor entries'),
      total: _requiredInt(json, 'total', 'wrong visitor entries'),
    );
  }
}

class SocietyGatekeeperStayDuration {
  const SocietyGatekeeperStayDuration({
    required this.entryReasonId,
    required this.entryReasonName,
    required this.configuredMinutes,
    required this.averageActualMinutes,
    required this.sampleSize,
  });

  final String entryReasonId;
  final String entryReasonName;
  final int configuredMinutes;
  final double? averageActualMinutes;
  final int sampleSize;

  factory SocietyGatekeeperStayDuration.fromJson(Object? value) {
    final json = _requireObject(value, 'visitor stay duration');
    return SocietyGatekeeperStayDuration(
      entryReasonId: _requiredString(json, 'entryReasonId', 'visitor stay'),
      entryReasonName: _requiredString(json, 'entryReasonName', 'visitor stay'),
      configuredMinutes:
          _requiredInt(json, 'configuredMinutes', 'visitor stay'),
      averageActualMinutes:
          _optionalDouble(json, 'averageActualMinutes', 'visitor stay'),
      sampleSize: _requiredInt(json, 'sampleSize', 'visitor stay'),
    );
  }
}

class SocietyGatekeeperUsage {
  const SocietyGatekeeperUsage({
    required this.visitorsToday,
    required this.visitorsStillInside,
    required this.parcelsToday,
    required this.staffStillInside,
    required this.panicAlertsLastWeek,
    required this.dailyVisitorIn,
    required this.dailyStaffIn,
  });

  final int visitorsToday;
  final int visitorsStillInside;
  final int parcelsToday;
  final int staffStillInside;
  final int panicAlertsLastWeek;
  final List<SocietyGatekeeperDailyCount> dailyVisitorIn;
  final List<SocietyGatekeeperDailyCount> dailyStaffIn;

  factory SocietyGatekeeperUsage.fromJson(Object? value) {
    final json = _requireObject(value, 'usage summary');
    return SocietyGatekeeperUsage(
      visitorsToday: _requiredInt(json, 'visitorsToday', 'usage summary'),
      visitorsStillInside:
          _requiredInt(json, 'visitorsStillInside', 'usage summary'),
      parcelsToday: _requiredInt(json, 'parcelsToday', 'usage summary'),
      staffStillInside: _requiredInt(json, 'staffStillInside', 'usage summary'),
      panicAlertsLastWeek:
          _requiredInt(json, 'panicAlertsLastWeek', 'usage summary'),
      dailyVisitorIn: _requiredList(
        json,
        'dailyVisitorIn',
        'usage summary',
        SocietyGatekeeperDailyCount.fromJson,
      ),
      dailyStaffIn: _requiredList(
        json,
        'dailyStaffIn',
        'usage summary',
        SocietyGatekeeperDailyCount.fromJson,
      ),
    );
  }
}

class SocietyGatekeeperOverview {
  const SocietyGatekeeperOverview({
    required this.checkedInVisitors,
    required this.checkedOutVisitors,
    required this.moveIns,
    required this.moveOuts,
    required this.incidents,
    required this.patrolReports,
    required this.usage,
    required this.wrongVisitorEntries,
    required this.stayDurations,
    this.unavailableServices = const {},
  });

  final List<SocietyGatekeeperVisitor> checkedInVisitors;
  final List<SocietyGatekeeperVisitor> checkedOutVisitors;
  final List<SocietyGatekeeperMoveIn> moveIns;
  final List<SocietyGatekeeperMoveOut> moveOuts;
  final List<SocietyGatekeeperIncident> incidents;
  final List<SocietyGatekeeperPatrolReportRow> patrolReports;
  final SocietyGatekeeperUsage usage;
  final SocietyGatekeeperWrongVisitorEntries? wrongVisitorEntries;
  final List<SocietyGatekeeperStayDuration> stayDurations;
  final Set<String> unavailableServices;
}

class SocietyGatekeeperMoveInOut {
  const SocietyGatekeeperMoveInOut({
    required this.moveIns,
    required this.moveOuts,
    this.activeMoveIns = const [],
    this.pendingMoveOuts = const [],
    this.movedOuts = const [],
    this.moveOutSummary,
  });

  final List<SocietyGatekeeperMoveIn> moveIns;
  final List<SocietyGatekeeperMoveOut> moveOuts;
  final List<SocietyGatekeeperMoveIn> activeMoveIns;
  final List<SocietyGatekeeperPendingMoveOut> pendingMoveOuts;
  final List<SocietyGatekeeperMovedOut> movedOuts;
  final SocietyGatekeeperMoveOutSummary? moveOutSummary;
}

class SocietyGatekeeperMoveOutSummary {
  const SocietyGatekeeperMoveOutSummary({
    required this.totalAmountDue,
    required this.totalExcessPaymentsAndIncentives,
    required this.net,
    required this.totalDefaulters,
    required this.paidIntimationsCount,
  });

  final double? totalAmountDue;
  final double? totalExcessPaymentsAndIncentives;
  final double? net;
  final int? totalDefaulters;
  final int paidIntimationsCount;

  factory SocietyGatekeeperMoveOutSummary.fromJson(Object? value) {
    final json = _requireObject(value, 'move-out summary');
    return SocietyGatekeeperMoveOutSummary(
      totalAmountDue:
          _optionalNumber(json, 'totalAmountDue', 'move-out summary'),
      totalExcessPaymentsAndIncentives: _optionalNumber(
        json,
        'totalExcessPaymentsAndIncentives',
        'move-out summary',
      ),
      net: _optionalNumber(json, 'net', 'move-out summary'),
      totalDefaulters:
          _optionalInt(json, 'totalDefaulters', 'move-out summary'),
      paidIntimationsCount:
          _requiredInt(json, 'paidIntimationsCount', 'move-out summary'),
    );
  }
}

class SocietyGatekeeperPendingMoveOut {
  const SocietyGatekeeperPendingMoveOut({
    required this.slNo,
    required this.unitId,
    required this.unitLabel,
    required this.initiatedDate,
    this.users = const [],
  });

  final int slNo;
  final String unitId;
  final String unitLabel;
  final String? initiatedDate;
  final List<SocietyGatekeeperMoveOutUser> users;

  factory SocietyGatekeeperPendingMoveOut.fromJson(Object? value) {
    final json = _requireObject(value, 'pending move-out');
    return SocietyGatekeeperPendingMoveOut(
      slNo: _requiredInt(json, 'slNo', 'pending move-out'),
      unitId: _requiredString(json, 'unitId', 'pending move-out'),
      unitLabel: _requiredString(json, 'unitLabel', 'pending move-out'),
      initiatedDate: _optionalString(json, 'initiatedDate', 'pending move-out'),
      users: _optionalList(
        json,
        'users',
        'pending move-out',
        SocietyGatekeeperMoveOutUser.fromJson,
      ),
    );
  }
}

class SocietyGatekeeperMovedOut {
  const SocietyGatekeeperMovedOut({
    required this.slNo,
    required this.unitId,
    required this.unitLabel,
    required this.movedOutDate,
    this.users = const [],
  });

  final int slNo;
  final String unitId;
  final String unitLabel;
  final String movedOutDate;
  final List<SocietyGatekeeperMoveOutUser> users;

  factory SocietyGatekeeperMovedOut.fromJson(Object? value) {
    final json = _requireObject(value, 'moved-out record');
    return SocietyGatekeeperMovedOut(
      slNo: _requiredInt(json, 'slNo', 'moved-out record'),
      unitId: _requiredString(json, 'unitId', 'moved-out record'),
      unitLabel: _requiredString(json, 'unitLabel', 'moved-out record'),
      movedOutDate: _requiredString(json, 'movedOutDate', 'moved-out record'),
      users: _optionalList(
        json,
        'users',
        'moved-out record',
        SocietyGatekeeperMoveOutUser.fromJson,
      ),
    );
  }
}

class SocietyGatekeeperMoveInOutDashboard {
  const SocietyGatekeeperMoveInOutDashboard({
    required this.activeMoveIns,
    required this.moveInHistory,
    required this.moveOuts,
    required this.pendingMoveOuts,
    required this.movedOuts,
    required this.moveOutSummary,
  });

  final List<SocietyGatekeeperMoveIn> activeMoveIns;
  final List<SocietyGatekeeperMoveIn> moveInHistory;
  final List<SocietyGatekeeperMoveOut> moveOuts;
  final List<SocietyGatekeeperPendingMoveOut> pendingMoveOuts;
  final List<SocietyGatekeeperMovedOut> movedOuts;
  final SocietyGatekeeperMoveOutSummary moveOutSummary;
}

class SocietyAdminGatekeeperRepository {
  SocietyAdminGatekeeperRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyGatekeeperMoveInOut> loadMoveInOut() async {
    late final List<SocietyGatekeeperMoveIn> moveIns;
    late final List<SocietyGatekeeperMoveOut> moveOuts;

    await Future.wait<void>([
      _loadList(
        'gatekeeper/move-in?pendingOnly=false',
        SocietyGatekeeperMoveIn.fromJson,
      ).then<void>((value) => moveIns = value),
      _loadList(
        'gatekeeper/move-out',
        SocietyGatekeeperMoveOut.fromJson,
      ).then<void>((value) => moveOuts = value),
    ]);

    return SocietyGatekeeperMoveInOut(
      moveIns: moveIns,
      moveOuts: moveOuts,
    );
  }

  Future<SocietyGatekeeperMoveInOutDashboard> loadMoveInOutDashboard() async {
    late final List<SocietyGatekeeperMoveIn> activeMoveIns;
    late final List<SocietyGatekeeperMoveIn> moveInHistory;
    late final List<SocietyGatekeeperMoveOut> moveOuts;
    late final List<SocietyGatekeeperPendingMoveOut> pendingMoveOuts;
    late final List<SocietyGatekeeperMovedOut> movedOuts;
    late final SocietyGatekeeperMoveOutSummary moveOutSummary;

    await Future.wait<void>([
      loadMoveInRequests(pendingOnly: true)
          .then<void>((value) => activeMoveIns = value),
      loadMoveInRequests(pendingOnly: false)
          .then<void>((value) => moveInHistory = value),
      _loadList('gatekeeper/move-out', SocietyGatekeeperMoveOut.fromJson)
          .then<void>((value) => moveOuts = value),
      _loadList(
        'gatekeeper/move-out/pending',
        SocietyGatekeeperPendingMoveOut.fromJson,
      ).then<void>((value) => pendingMoveOuts = value),
      _loadList(
        'gatekeeper/move-out/moved-out',
        SocietyGatekeeperMovedOut.fromJson,
      ).then<void>((value) => movedOuts = value),
      _loadObject(
        'gatekeeper/move-out/summary',
        SocietyGatekeeperMoveOutSummary.fromJson,
      ).then<void>((value) => moveOutSummary = value),
    ]);

    return SocietyGatekeeperMoveInOutDashboard(
      activeMoveIns: activeMoveIns,
      moveInHistory: moveInHistory,
      moveOuts: moveOuts,
      pendingMoveOuts: pendingMoveOuts,
      movedOuts: movedOuts,
      moveOutSummary: moveOutSummary,
    );
  }

  Future<List<SocietyGatekeeperMoveIn>> loadMoveInRequests({
    required bool pendingOnly,
  }) =>
      _loadList(
        'gatekeeper/move-in?pendingOnly=$pendingOnly',
        SocietyGatekeeperMoveIn.fromJson,
      );

  Future<SocietyGatekeeperMoveInDetail> loadMoveInDetail(String id) =>
      _loadObject(
        'gatekeeper/move-in/${Uri.encodeComponent(id)}',
        SocietyGatekeeperMoveInDetail.fromJson,
      );

  Future<void> scheduleMoveIn({
    required String id,
    required String scheduledMoveInAt,
  }) async {
    await _api.post(
      'gatekeeper/move-in/${Uri.encodeComponent(id)}/schedule',
      {'scheduledMoveInAt': scheduledMoveInAt},
    );
  }

  Future<void> allowMoveOut(String unitId) async {
    await _api.post(
      'gatekeeper/move-out/${Uri.encodeComponent(unitId)}/allow',
      const {},
    );
  }

  Future<void> setMoveOutHasDues({
    required String unitId,
    required bool hasDues,
  }) async {
    await _api.patch(
      'gatekeeper/move-out/${Uri.encodeComponent(unitId)}/has-dues',
      {'hasDues': hasDues},
    );
  }

  Future<void> recordMoveOutPaymentIntimation(String unitId) async {
    await _api.post('gatekeeper/move-out/payment-intimations', {
      'unitId': unitId,
    });
  }

  Future<void> deletePendingMoveOut(String unitId) async {
    await _api.delete(
      'gatekeeper/move-out/pending/${Uri.encodeComponent(unitId)}',
    );
  }

  Future<List<SocietyGatekeeperPatrolScanDetail>> loadPatrolDayDetails(
    String date,
  ) =>
      _loadList(
        'gatekeeper/patrol/report/${Uri.encodeComponent(date)}',
        SocietyGatekeeperPatrolScanDetail.fromJson,
      );

  Future<List<SocietyGatekeeperPatrolScanDetail>> loadRecentPatrolScans({
    int hours = 12,
  }) =>
      _loadList(
        'gatekeeper/patrol/scans/recent?hours=$hours',
        SocietyGatekeeperPatrolScanDetail.fromJson,
      );

  Future<SocietyGatekeeperOverview> loadOverview({
    required String from,
    required String to,
    bool visitorsOnly = false,
  }) async {
    final unavailableServices = <String>{};
    if (visitorsOnly) {
      var checkedInVisitors = <SocietyGatekeeperVisitor>[];
      var checkedOutVisitors = <SocietyGatekeeperVisitor>[];
      await Future.wait<void>([
        _loadOrMarkUnavailable(
          'visitors.checked-in',
          unavailableServices,
          () => _loadList(
            'gatekeeper/visitors/checked-in',
            SocietyGatekeeperVisitor.fromJson,
          ),
          (value) => checkedInVisitors = value,
        ),
        _loadOrMarkUnavailable(
          'visitors.checked-out',
          unavailableServices,
          () => _loadList(
            'gatekeeper/visitors/checked-out',
            SocietyGatekeeperVisitor.fromJson,
          ),
          (value) => checkedOutVisitors = value,
        ),
      ]);
      return SocietyGatekeeperOverview(
        checkedInVisitors: checkedInVisitors,
        checkedOutVisitors: checkedOutVisitors,
        moveIns: const [],
        moveOuts: const [],
        incidents: const [],
        patrolReports: const [],
        usage: const SocietyGatekeeperUsage(
          visitorsToday: 0,
          visitorsStillInside: 0,
          parcelsToday: 0,
          staffStillInside: 0,
          panicAlertsLastWeek: 0,
          dailyVisitorIn: [],
          dailyStaffIn: [],
        ),
        wrongVisitorEntries: null,
        stayDurations: const [],
        unavailableServices: Set.unmodifiable(unavailableServices),
      );
    }

    var checkedInVisitors = <SocietyGatekeeperVisitor>[];
    var checkedOutVisitors = <SocietyGatekeeperVisitor>[];
    var moveIns = <SocietyGatekeeperMoveIn>[];
    var moveOuts = <SocietyGatekeeperMoveOut>[];
    var incidents = <SocietyGatekeeperIncident>[];
    var patrolReports = <SocietyGatekeeperPatrolReportRow>[];
    SocietyGatekeeperWrongVisitorEntries? wrongVisitorEntries;
    var stayDurations = <SocietyGatekeeperStayDuration>[];
    var usage = const SocietyGatekeeperUsage(
      visitorsToday: 0,
      visitorsStillInside: 0,
      parcelsToday: 0,
      staffStillInside: 0,
      panicAlertsLastWeek: 0,
      dailyVisitorIn: [],
      dailyStaffIn: [],
    );

    await Future.wait<void>([
      _loadOrMarkUnavailable(
        'visitors.checked-in',
        unavailableServices,
        () => _loadList(
          'gatekeeper/visitors/checked-in',
          SocietyGatekeeperVisitor.fromJson,
        ),
        (value) => checkedInVisitors = value,
      ),
      _loadOrMarkUnavailable(
        'visitors.checked-out',
        unavailableServices,
        () => _loadList(
          'gatekeeper/visitors/checked-out',
          SocietyGatekeeperVisitor.fromJson,
        ),
        (value) => checkedOutVisitors = value,
      ),
      _loadOrMarkUnavailable(
        'move-in',
        unavailableServices,
        () => _loadList(
          'gatekeeper/move-in?pendingOnly=false',
          SocietyGatekeeperMoveIn.fromJson,
        ),
        (value) => moveIns = value,
      ),
      _loadOrMarkUnavailable(
        'move-out',
        unavailableServices,
        () => _loadList(
          'gatekeeper/move-out',
          SocietyGatekeeperMoveOut.fromJson,
        ),
        (value) => moveOuts = value,
      ),
      _loadOrMarkUnavailable(
        'incidents',
        unavailableServices,
        () => _loadList(
          'gatekeeper/incidents',
          SocietyGatekeeperIncident.fromJson,
        ),
        (value) => incidents = value,
      ),
      _loadOrMarkUnavailable(
        'patrol',
        unavailableServices,
        () => _loadList(
          'gatekeeper/patrol/report?from=${_queryDate(from)}&to=${_queryDate(to)}',
          SocietyGatekeeperPatrolReportRow.fromJson,
        ),
        (value) => patrolReports = value,
      ),
      _loadOrMarkUnavailable(
        'usage-summary',
        unavailableServices,
        () => _loadObject(
          'gatekeeper/usage-summary?from=${_queryDate(from)}&to=${_queryDate(to)}',
          SocietyGatekeeperUsage.fromJson,
        ),
        (value) => usage = value,
      ),
      _loadOrMarkUnavailable(
        'usage.wrong-visitor-entries',
        unavailableServices,
        () => _loadObject(
          'gatekeeper/usage-summary/wrong-visitor-entries',
          SocietyGatekeeperWrongVisitorEntries.fromJson,
        ),
        (value) => wrongVisitorEntries = value,
      ),
      _loadOrMarkUnavailable(
        'usage.stay-duration',
        unavailableServices,
        () => _loadList(
          'gatekeeper/usage-summary/stay-duration',
          SocietyGatekeeperStayDuration.fromJson,
        ),
        (value) => stayDurations = value,
      ),
    ]);

    return SocietyGatekeeperOverview(
      checkedInVisitors: checkedInVisitors,
      checkedOutVisitors: checkedOutVisitors,
      moveIns: moveIns,
      moveOuts: moveOuts,
      incidents: incidents,
      patrolReports: patrolReports,
      usage: usage,
      wrongVisitorEntries: wrongVisitorEntries,
      stayDurations: stayDurations,
      unavailableServices: Set.unmodifiable(unavailableServices),
    );
  }

  Future<void> _loadOrMarkUnavailable<T>(
    String service,
    Set<String> unavailableServices,
    Future<T> Function() load,
    void Function(T value) onLoaded,
  ) async {
    try {
      onLoaded(await load());
    } on SocietyAdminApiException catch (error) {
      if (error.statusCode != 404 && error.statusCode != 501) rethrow;
      unavailableServices.add(service);
    }
  }

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw const SocietyAdminApiException(
        'The server returned invalid Gatekeeper data.',
      );
    }
    final result = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        result.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid Gatekeeper response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(result);
  }

  Future<T> _loadObject<T>(
    String path,
    T Function(Object?) parse,
  ) async {
    try {
      return parse(await _api.get(path));
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid Gatekeeper response: ${error.message}',
      );
    }
  }
}

String _queryDate(String value) => Uri.encodeQueryComponent(value);

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requiredString(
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
    'Invalid "$key" in $context; expected a string or null.',
  );
}

double? _optionalNumber(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is num) return value?.toDouble();
  throw FormatException(
    'Invalid "$key" in $context; expected a number or null.',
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
    'Invalid "$key" in $context; expected an integer or null.',
  );
}

int _requiredInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

double? _optionalDouble(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is num) return value?.toDouble();
  throw FormatException(
    'Invalid "$key" in $context; expected a number or null.',
  );
}

bool _requiredBool(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

List<T> _requiredList<T>(
  Map<String, dynamic> json,
  String key,
  String context,
  T Function(Object?) parseItem,
) {
  final value = json[key];
  if (value is! List) {
    throw FormatException('Invalid "$key" in $context; expected a list.');
  }
  try {
    return value.map(parseItem).toList(growable: false);
  } on FormatException catch (error) {
    throw FormatException('Invalid "$key" in $context: ${error.message}');
  }
}

List<T> _optionalList<T>(
  Map<String, dynamic> json,
  String key,
  String context,
  T Function(Object?) parseItem,
) {
  final value = json[key];
  if (value == null) return const [];
  if (value is! List) {
    throw FormatException('Invalid "$key" in $context; expected a list.');
  }
  try {
    return value.map(parseItem).toList(growable: false);
  } on FormatException catch (error) {
    throw FormatException('Invalid "$key" in $context: ${error.message}');
  }
}
