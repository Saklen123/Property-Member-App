class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.read,
    required this.createdAt,
    this.type,
    this.linkUrl,
    this.visitorId,
    this.visitorStatus,
    this.requiresAction = false,
  });

  final String id;
  final String title;
  final String message;
  final bool read;
  final DateTime? createdAt;
  final String? type;
  final String? linkUrl;
  final String? visitorId;
  final String? visitorStatus;
  final bool requiresAction;

  bool get canRespondToVisitor =>
      requiresAction &&
      visitorId?.trim().isNotEmpty == true &&
      visitorStatus?.toUpperCase() == 'PENDING_APPROVAL';

  factory NotificationItem.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Notification must be an object.');
    }

    String requiredString(String key) {
      final field = value[key];
      if (field is! String || field.trim().isEmpty) {
        throw FormatException('Notification is missing "$key".');
      }
      return field;
    }

    String? optionalString(String key) {
      final field = value[key];
      if (field == null || field is String) return field as String?;
      throw FormatException('Notification field "$key" must be a string.');
    }

    final rawMetadata = value['metadata'];
    if (rawMetadata != null && rawMetadata is! Map<String, dynamic>) {
      throw const FormatException(
        'Notification field "metadata" must be an object.',
      );
    }
    final metadata = rawMetadata as Map<String, dynamic>? ?? const {};

    String? optionalMetadataString(String key) {
      final field = value[key] ?? metadata[key];
      if (field == null || field is String) return field as String?;
      throw FormatException('Notification field "$key" must be a string.');
    }

    final rawRequiresAction = value['requiresAction'] ?? metadata['requiresAction'];
    final requiresAction = rawRequiresAction == true ||
        rawRequiresAction?.toString().toLowerCase() == 'true';
    final notificationId = requiredString('id');
    final visitorId = optionalMetadataString('visitorId') ??
        (notificationId.startsWith('visitor:')
            ? notificationId.substring('visitor:'.length)
            : null);

    final rawMessage = value['message'] ?? value['body'];
    if (rawMessage is! String) {
      throw const FormatException('Notification is missing "message".');
    }

    final rawRead = value['read'] ?? value['isRead'] ?? false;
    if (rawRead is! bool) {
      throw const FormatException('Notification field "read" must be a bool.');
    }

    final rawCreatedAt = value['createdAt'];
    final createdAt = switch (rawCreatedAt) {
      null => null,
      String value => DateTime.tryParse(value),
      _ => throw const FormatException(
          'Notification field "createdAt" must be a string.',
        ),
    };
    if (rawCreatedAt != null && createdAt == null) {
      throw const FormatException(
        'Notification field "createdAt" is not a valid date.',
      );
    }

    return NotificationItem(
      id: notificationId,
      title: requiredString('title'),
      message: rawMessage,
      read: rawRead,
      createdAt: createdAt,
      type: optionalString('type') ?? optionalString('templateKey'),
      linkUrl: optionalString('linkUrl') ?? optionalString('route'),
      visitorId: visitorId,
      visitorStatus: optionalMetadataString('visitorStatus') ??
          optionalMetadataString('status'),
      requiresAction: requiresAction,
    );
  }

  NotificationItem copyWith({bool? read}) => NotificationItem(
        id: id,
        title: title,
        message: message,
        read: read ?? this.read,
        createdAt: createdAt,
        type: type,
        linkUrl: linkUrl,
        visitorId: visitorId,
        visitorStatus: visitorStatus,
        requiresAction: requiresAction,
      );
}
