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

class SocietyGatekeeperPatrolScan {
  const SocietyGatekeeperPatrolScan({
    required this.guardName,
    required this.scannedAt,
    required this.locationMismatch,
  });

  final String guardName;
  final String scannedAt;
  final bool locationMismatch;

  factory SocietyGatekeeperPatrolScan.fromJson(Object? value) {
    final json = _requireObject(value, 'patrol scan');
    return SocietyGatekeeperPatrolScan(
      guardName: _requiredString(json, 'guardName', 'patrol scan'),
      scannedAt: _requiredString(json, 'scannedAt', 'patrol scan'),
      locationMismatch: _requiredBool(json, 'locationMismatch', 'patrol scan'),
    );
  }
}

class SocietyGatekeeperPatrolDay {
  const SocietyGatekeeperPatrolDay({
    required this.checkpointId,
    required this.checkpointName,
    required this.date,
    required this.status,
    required this.scans,
  });

  final String checkpointId;
  final String checkpointName;
  final String date;
  final String status;
  final List<SocietyGatekeeperPatrolScan> scans;

  factory SocietyGatekeeperPatrolDay.fromJson(Object? value) {
    final json = _requireObject(value, 'patrol report row');
    return SocietyGatekeeperPatrolDay(
      checkpointId: _requiredString(json, 'checkpointId', 'patrol report row'),
      checkpointName:
          _requiredString(json, 'checkpointName', 'patrol report row'),
      date: _requiredString(json, 'date', 'patrol report row'),
      status: _requiredString(json, 'status', 'patrol report row'),
      scans: _requiredList(
        json,
        'scans',
        'patrol report row',
        SocietyGatekeeperPatrolScan.fromJson,
      ),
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
    required this.patrolDays,
    required this.usage,
  });

  final List<SocietyGatekeeperVisitor> checkedInVisitors;
  final List<SocietyGatekeeperVisitor> checkedOutVisitors;
  final List<SocietyGatekeeperMoveIn> moveIns;
  final List<SocietyGatekeeperMoveOut> moveOuts;
  final List<SocietyGatekeeperIncident> incidents;
  final List<SocietyGatekeeperPatrolDay> patrolDays;
  final SocietyGatekeeperUsage usage;
}

class SocietyGatekeeperMoveInOut {
  const SocietyGatekeeperMoveInOut({
    required this.moveIns,
    required this.moveOuts,
  });

  final List<SocietyGatekeeperMoveIn> moveIns;
  final List<SocietyGatekeeperMoveOut> moveOuts;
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

  Future<SocietyGatekeeperOverview> loadOverview({
    required String from,
    required String to,
    bool visitorsOnly = false,
  }) async {
    if (visitorsOnly) {
      late final List<SocietyGatekeeperVisitor> checkedInVisitors;
      late final List<SocietyGatekeeperVisitor> checkedOutVisitors;
      await Future.wait<void>([
        _loadList(
          'gatekeeper/visitors/checked-in',
          SocietyGatekeeperVisitor.fromJson,
        ).then<void>((value) => checkedInVisitors = value),
        _loadList(
          'gatekeeper/visitors/checked-out',
          SocietyGatekeeperVisitor.fromJson,
        ).then<void>((value) => checkedOutVisitors = value),
      ]);
      return SocietyGatekeeperOverview(
        checkedInVisitors: checkedInVisitors,
        checkedOutVisitors: checkedOutVisitors,
        moveIns: const [],
        moveOuts: const [],
        incidents: const [],
        patrolDays: const [],
        usage: const SocietyGatekeeperUsage(
          visitorsToday: 0,
          visitorsStillInside: 0,
          parcelsToday: 0,
          staffStillInside: 0,
          panicAlertsLastWeek: 0,
          dailyVisitorIn: [],
          dailyStaffIn: [],
        ),
      );
    }

    late final List<SocietyGatekeeperVisitor> checkedInVisitors;
    late final List<SocietyGatekeeperVisitor> checkedOutVisitors;
    late final List<SocietyGatekeeperMoveIn> moveIns;
    late final List<SocietyGatekeeperMoveOut> moveOuts;
    late final List<SocietyGatekeeperIncident> incidents;
    late final List<SocietyGatekeeperPatrolDay> patrolDays;
    late final SocietyGatekeeperUsage usage;

    await Future.wait<void>([
      _loadList(
        'gatekeeper/visitors/checked-in',
        SocietyGatekeeperVisitor.fromJson,
      ).then<void>((value) => checkedInVisitors = value),
      _loadList(
        'gatekeeper/visitors/checked-out',
        SocietyGatekeeperVisitor.fromJson,
      ).then<void>((value) => checkedOutVisitors = value),
      _loadList(
        'gatekeeper/move-in?pendingOnly=false',
        SocietyGatekeeperMoveIn.fromJson,
      ).then<void>((value) => moveIns = value),
      _loadList('gatekeeper/move-out', SocietyGatekeeperMoveOut.fromJson)
          .then<void>((value) => moveOuts = value),
      _loadList('gatekeeper/incidents', SocietyGatekeeperIncident.fromJson)
          .then<void>((value) => incidents = value),
      _loadList(
        'gatekeeper/patrol/report?from=${_queryDate(from)}&to=${_queryDate(to)}',
        SocietyGatekeeperPatrolDay.fromJson,
      ).then<void>((value) => patrolDays = value),
      _loadObject(
        'gatekeeper/usage-summary?from=${_queryDate(from)}&to=${_queryDate(to)}',
        SocietyGatekeeperUsage.fromJson,
      ).then<void>((value) => usage = value),
    ]);

    return SocietyGatekeeperOverview(
      checkedInVisitors: checkedInVisitors,
      checkedOutVisitors: checkedOutVisitors,
      moveIns: moveIns,
      moveOuts: moveOuts,
      incidents: incidents,
      patrolDays: patrolDays,
      usage: usage,
    );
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
