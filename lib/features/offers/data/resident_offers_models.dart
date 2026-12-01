class ResidentOffer {
  const ResidentOffer({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.linkUrl,
    required this.expiresAt,
  });

  final String id;
  final String title;
  final String imageUrl;
  final String linkUrl;
  final DateTime? expiresAt;

  factory ResidentOffer.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an offer object.');
    }

    String requiredString(String key) {
      final result = value[key];
      if (result is String && result.isNotEmpty) return result;
      throw FormatException('Offer is missing "$key".');
    }

    final expiresAtValue = value['expiresAt'];
    DateTime? expiresAt;
    if (expiresAtValue != null) {
      if (expiresAtValue is! String ||
          (expiresAt = DateTime.tryParse(expiresAtValue)) == null) {
        throw const FormatException('Offer has an invalid expiry date.');
      }
    }

    return ResidentOffer(
      id: requiredString('id'),
      title: requiredString('title'),
      imageUrl: requiredString('imageUrl'),
      linkUrl: requiredString('linkUrl'),
      expiresAt: expiresAt,
    );
  }
}
