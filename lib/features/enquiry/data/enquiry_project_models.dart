class EnquiryProject {
  const EnquiryProject({
    required this.id,
    required this.name,
    required this.city,
    required this.tagline,
    required this.description,
    required this.highlights,
    required this.coverImageUrl,
    required this.galleryImageUrls,
    required this.websiteUrl,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? city;
  final String? tagline;
  final String? description;
  final List<String> highlights;
  final String? coverImageUrl;
  final List<String> galleryImageUrls;
  final String? websiteUrl;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory EnquiryProject.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected a project object.');
    }

    String requiredString(String key) {
      final result = value[key];
      if (result is String && result.isNotEmpty) return result;
      throw FormatException('Project is missing "$key".');
    }

    String? optionalString(String key) {
      final result = value[key];
      if (result == null || result is String) return result as String?;
      throw FormatException('Project field "$key" must be a string or null.');
    }

    List<String> stringList(String key) {
      final result = value[key];
      if (result == null) return const [];
      if (result is! List || result.any((item) => item is! String)) {
        throw FormatException(
            'Project field "$key" must be a list of strings.');
      }
      return List.unmodifiable(result.cast<String>());
    }

    DateTime? optionalDateTime(String key) {
      final result = value[key];
      if (result == null) return null;
      if (result is! String) {
        throw FormatException(
            'Project field "$key" must be a date string or null.');
      }
      final parsed = DateTime.tryParse(result);
      if (parsed == null) {
        throw FormatException('Project field "$key" is not a valid date.');
      }
      return parsed;
    }

    return EnquiryProject(
      id: requiredString('id'),
      name: requiredString('name'),
      city: optionalString('city'),
      tagline: optionalString('tagline'),
      description: optionalString('description'),
      highlights: stringList('highlights'),
      coverImageUrl: optionalString('coverImageUrl'),
      galleryImageUrls: stringList('galleryImageUrls'),
      websiteUrl: optionalString('websiteUrl'),
      status: optionalString('status') ?? 'Active',
      createdAt: optionalDateTime('createdAt'),
      updatedAt: optionalDateTime('updatedAt'),
    );
  }
}
