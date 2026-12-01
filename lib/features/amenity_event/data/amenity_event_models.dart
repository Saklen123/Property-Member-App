class ResidentAmenity {
  const ResidentAmenity({
    required this.id,
    required this.name,
    required this.description,
    required this.paid,
    required this.ratePerPersonPerHourMinor,
    required this.bookingMode,
    required this.capacity,
    required this.slotMinutes,
    required this.bookingDays,
    required this.availableDays,
    required this.openTime,
    required this.closeTime,
    required this.advanceBookingDays,
    required this.active,
  });

  final String id;
  final String name;
  final String? description;
  final bool paid;
  final int ratePerPersonPerHourMinor;
  final String bookingMode;
  final int capacity;
  final int slotMinutes;
  final List<bool> bookingDays;
  final List<bool> availableDays;
  final String openTime;
  final String closeTime;
  final int advanceBookingDays;
  final bool active;

  String get rateLabel => paid
      ? '₹${(ratePerPersonPerHourMinor / 100).toStringAsFixed(2)}/person/hr'
      : 'Free';

  factory ResidentAmenity.fromJson(Object? value) {
    final json = _requireObject(value, 'amenity');
    final mode = _requireString(json, 'bookingMode', 'amenity');
    if (mode != 'SHARED' && mode != 'EXCLUSIVE') {
      throw FormatException('Unknown amenity booking mode: $mode');
    }
    return ResidentAmenity(
      id: _requireString(json, 'id', 'amenity'),
      name: _requireString(json, 'name', 'amenity'),
      description: _optionalString(json, 'description', 'amenity'),
      paid: _requireBool(json, 'paid', 'amenity'),
      ratePerPersonPerHourMinor:
          _requireInt(json, 'ratePerPersonPerHourMinor', 'amenity'),
      bookingMode: mode,
      capacity: _requireInt(json, 'capacity', 'amenity'),
      slotMinutes: _requireInt(json, 'slotMinutes', 'amenity'),
      bookingDays: _requireBoolList(json, 'bookingDays', 'amenity'),
      availableDays: _requireBoolList(json, 'availableDays', 'amenity'),
      openTime: _requireString(json, 'openTime', 'amenity'),
      closeTime: _requireString(json, 'closeTime', 'amenity'),
      advanceBookingDays: _requireInt(json, 'advanceBookingDays', 'amenity'),
      active: _requireBool(json, 'active', 'amenity'),
    );
  }
}

class ResidentAmenitySlot {
  const ResidentAmenitySlot({
    required this.startsAt,
    required this.endsAt,
    required this.booked,
    required this.capacity,
    required this.available,
    required this.elapsed,
  });

  final DateTime startsAt;
  final DateTime endsAt;
  final int booked;
  final int capacity;
  final bool available;
  final bool elapsed;

  int get placesLeft => capacity - booked;
  bool get canBook =>
      available && placesLeft > 0 && !elapsed && endsAt.isAfter(DateTime.now());

  factory ResidentAmenitySlot.fromJson(Object? value) {
    final json = _requireObject(value, 'amenity slot');
    return ResidentAmenitySlot(
      startsAt: _requireDateTime(json, 'startsAt', 'amenity slot'),
      endsAt: _requireDateTime(json, 'endsAt', 'amenity slot'),
      booked: _requireInt(json, 'booked', 'amenity slot'),
      capacity: _requireInt(json, 'capacity', 'amenity slot'),
      available: _requireBool(json, 'available', 'amenity slot'),
      elapsed: _requireBool(json, 'elapsed', 'amenity slot'),
    );
  }
}

class ResidentAmenityBooking {
  const ResidentAmenityBooking({
    required this.id,
    required this.amenityId,
    required this.amenityName,
    required this.unitId,
    required this.unitLabel,
    required this.startsAt,
    required this.endsAt,
    required this.persons,
    required this.kind,
    required this.status,
    required this.rateAtBookingMinor,
    required this.chargeMinor,
    required this.netChargeMinor,
    required this.notes,
  });

  final String id;
  final String amenityId;
  final String amenityName;
  final String unitId;
  final String unitLabel;
  final DateTime startsAt;
  final DateTime endsAt;
  final int persons;
  final String kind;
  final String status;
  final int rateAtBookingMinor;
  final int chargeMinor;
  final int netChargeMinor;
  final String? notes;

  factory ResidentAmenityBooking.fromJson(Object? value) {
    final json = _requireObject(value, 'amenity booking');
    final status = _requireString(json, 'status', 'amenity booking');
    if (!const {'CONFIRMED', 'CANCELLED', 'COMPLETED', 'NO_SHOW'}
        .contains(status)) {
      throw FormatException('Unknown amenity booking status: $status');
    }
    return ResidentAmenityBooking(
      id: _requireString(json, 'id', 'amenity booking'),
      amenityId: _requireString(json, 'amenityId', 'amenity booking'),
      amenityName: _requireString(json, 'amenityName', 'amenity booking'),
      unitId: _requireString(json, 'unitId', 'amenity booking'),
      unitLabel: _requireString(json, 'unitLabel', 'amenity booking'),
      startsAt: _requireDateTime(json, 'startsAt', 'amenity booking'),
      endsAt: _requireDateTime(json, 'endsAt', 'amenity booking'),
      persons: _requireInt(json, 'persons', 'amenity booking'),
      kind: _requireString(json, 'kind', 'amenity booking'),
      status: status,
      rateAtBookingMinor:
          _requireInt(json, 'rateAtBookingMinor', 'amenity booking'),
      chargeMinor: _requireInt(json, 'chargeMinor', 'amenity booking'),
      netChargeMinor: _requireInt(json, 'netChargeMinor', 'amenity booking'),
      notes: _optionalString(json, 'notes', 'amenity booking'),
    );
  }
}

class ResidentCommunityEvent {
  const ResidentCommunityEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.amenityId,
    required this.amenityName,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.billing,
    required this.ticketPriceMinor,
    required this.maxGuests,
    required this.rsvpBy,
    required this.venueNote,
    required this.guestCount,
  });

  final String id;
  final String title;
  final String? description;
  final String amenityId;
  final String amenityName;
  final DateTime startsAt;
  final DateTime endsAt;
  final String status;
  final String billing;
  final int ticketPriceMinor;
  final int? maxGuests;
  final DateTime? rsvpBy;
  final String? venueNote;
  final int guestCount;

  factory ResidentCommunityEvent.fromJson(Object? value) {
    final json = _requireObject(value, 'event');
    return ResidentCommunityEvent(
      id: _requireString(json, 'id', 'event'),
      title: _requireString(json, 'title', 'event'),
      description: _optionalString(json, 'description', 'event'),
      amenityId: _requireString(json, 'amenityId', 'event'),
      amenityName: _requireString(json, 'amenityName', 'event'),
      startsAt: _requireDateTime(json, 'startsAt', 'event'),
      endsAt: _requireDateTime(json, 'endsAt', 'event'),
      status: _requireString(json, 'status', 'event'),
      billing: _requireString(json, 'billing', 'event'),
      ticketPriceMinor: _requireInt(json, 'ticketPriceMinor', 'event'),
      maxGuests: _optionalInt(json, 'maxGuests', 'event'),
      rsvpBy: _optionalDateTime(json, 'rsvpBy', 'event'),
      venueNote: _optionalString(json, 'venueNote', 'event'),
      guestCount: _requireInt(json, 'guestCount', 'event'),
    );
  }
}

class ResidentEventRsvp {
  const ResidentEventRsvp({
    required this.id,
    required this.eventId,
    required this.response,
    required this.guests,
    required this.respondedAt,
  });

  final String id;
  final String eventId;
  final String response;
  final int guests;
  final DateTime? respondedAt;

  factory ResidentEventRsvp.fromJson(Object? value) {
    final json = _requireObject(value, 'event RSVP');
    final response = _requireString(json, 'response', 'event RSVP');
    if (!const {'PENDING', 'ACCEPTED', 'DECLINED'}.contains(response)) {
      throw FormatException('Unknown event RSVP response: $response');
    }
    return ResidentEventRsvp(
      id: _requireString(json, 'id', 'event RSVP'),
      eventId: _requireString(json, 'eventId', 'event RSVP'),
      response: response,
      guests: _requireInt(json, 'guests', 'event RSVP'),
      respondedAt: _optionalDateTime(json, 'respondedAt', 'event RSVP'),
    );
  }
}

class ResidentEventInvitation {
  const ResidentEventInvitation({required this.event, required this.myRsvp});

  final ResidentCommunityEvent event;
  final ResidentEventRsvp? myRsvp;

  factory ResidentEventInvitation.fromJson(Object? value) {
    final json = _requireObject(value, 'resident event invitation');
    final rsvp = json['myRsvp'];
    if (rsvp != null && rsvp is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid "myRsvp" in resident event invitation.',
      );
    }
    return ResidentEventInvitation(
      event: ResidentCommunityEvent.fromJson(json['event']),
      myRsvp: rsvp == null ? null : ResidentEventRsvp.fromJson(rsvp),
    );
  }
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
    'Invalid "$key" in $context; expected a string or null.',
  );
}

int _requireInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context; expected a number.');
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
    'Invalid "$key" in $context; expected a number or null.',
  );
}

bool _requireBool(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

List<bool> _requireBoolList(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is! List || value.any((item) => item is! bool)) {
    throw FormatException(
      'Invalid "$key" in $context; expected a list of booleans.',
    );
  }
  return value.cast<bool>();
}

DateTime _requireDateTime(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = DateTime.tryParse(_requireString(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}

DateTime? _optionalDateTime(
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
