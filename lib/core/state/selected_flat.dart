import 'package:flutter/foundation.dart';

class SelectedFlat {
  SelectedFlat._();

  static final ValueNotifier<String> flat = ValueNotifier<String>('');

  static final ValueNotifier<String> tower = ValueNotifier<String>('');
  static final ValueNotifier<String> residentName = ValueNotifier<String>('');
  static final ValueNotifier<String> unitSummary =
      ValueNotifier<String>('Unit details unavailable');
  static final ValueNotifier<String?> profilePhotoUrl =
      ValueNotifier<String?>(null);
  static final ValueNotifier<String> unitCategory =
      ValueNotifier<String>('FLAT');

  static void set({
    required String flatName,
    required String towerName,
    String category = 'FLAT',
  }) {
    flat.value = flatName;
    tower.value = towerName;
    unitCategory.value = category;
    final normalizedCategory = unitCategory.value.toUpperCase();
    if (flatName.isEmpty) {
      unitSummary.value = 'Unit details unavailable';
    } else if (normalizedCategory == 'SHOP' ||
        normalizedCategory == 'OFFICE') {
      final label = normalizedCategory == 'SHOP' ? 'Shop' : 'Office';
      unitSummary.value = '$label $flatName';
    } else {
      unitSummary.value =
          towerName.isEmpty ? 'Unit $flatName' : '$towerName • Unit $flatName';
    }
  }
}
