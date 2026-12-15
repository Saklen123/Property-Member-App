import '../../../amenity_event/data/amenity_event_models.dart';

class SocietyAdminEvent {
  const SocietyAdminEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.amenityName,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.billing,
    required this.hostUnitLabel,
    required this.ticketPriceMinor,
    required this.invitedCount,
    required this.acceptedCount,
    required this.declinedCount,
    required this.guestCount,
  });

  final String id;
  final String title;
  final String? description;
  final String amenityName;
  final DateTime startsAt;
  final DateTime endsAt;
  final String status;
  final String billing;
  final String? hostUnitLabel;
  final int ticketPriceMinor;
  final int invitedCount;
  final int acceptedCount;
  final int declinedCount;
  final int guestCount;

  factory SocietyAdminEvent.fromJson(Object? value) {
    final json = _object(value, 'event');
    return SocietyAdminEvent(
      id: _string(json, 'id', 'event'),
      title: _string(json, 'title', 'event'),
      description: _optionalString(json, 'description', 'event'),
      amenityName: _string(json, 'amenityName', 'event'),
      startsAt: _dateTime(json, 'startsAt', 'event'),
      endsAt: _dateTime(json, 'endsAt', 'event'),
      status: _string(json, 'status', 'event'),
      billing: _string(json, 'billing', 'event'),
      hostUnitLabel: _optionalString(json, 'hostUnitLabel', 'event'),
      ticketPriceMinor: _integer(json, 'ticketPriceMinor', 'event'),
      invitedCount: _integer(json, 'invitedCount', 'event'),
      acceptedCount: _integer(json, 'acceptedCount', 'event'),
      declinedCount: _integer(json, 'declinedCount', 'event'),
      guestCount: _integer(json, 'guestCount', 'event'),
    );
  }
}

class SocietyAdminAmenityEventData {
  const SocietyAdminAmenityEventData({
    required this.amenities,
    required this.events,
  });

  final List<ResidentAmenity> amenities;
  final List<SocietyAdminEvent> events;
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

DateTime _dateTime(Map<String, dynamic> json, String key, String context) {
  final value = DateTime.tryParse(_string(json, key, context));
  if (value != null) return value;
  throw FormatException('Invalid "$key" in $context.');
}
