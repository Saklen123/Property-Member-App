class ResidentEmergencyContact {
  const ResidentEmergencyContact({
    required this.id,
    required this.name,
    required this.number,
    required this.description,
    required this.alternateNumber,
  });

  factory ResidentEmergencyContact.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an emergency contact object.');
    }

    final id = value['id'];
    final name = value['name'];
    final number = value['number'];
    final description = value['description'];
    final alternateNumber = value['alternateNumber'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Invalid emergency contact id.');
    }
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Invalid emergency contact name.');
    }
    if (number is! String || number.trim().isEmpty) {
      throw const FormatException('Invalid emergency contact number.');
    }
    if (description != null && description is! String) {
      throw const FormatException('Invalid emergency contact description.');
    }
    if (alternateNumber != null && alternateNumber is! String) {
      throw const FormatException(
        'Invalid alternate emergency contact number.',
      );
    }

    return ResidentEmergencyContact(
      id: id,
      name: name.trim(),
      number: number.trim(),
      description: (description as String?)?.trim(),
      alternateNumber: (alternateNumber as String?)?.trim(),
    );
  }

  final String id;
  final String name;
  final String number;
  final String? description;
  final String? alternateNumber;
}
