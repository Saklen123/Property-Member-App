import 'package:flutter/foundation.dart';

class SelectedFlat {
  SelectedFlat._();

  /// Holds the user's currently active flat, e.g. "A-1201".
  /// Tower can be derived or stored alongside.
  static final ValueNotifier<String> flat = ValueNotifier<String>('A-1201');

  static final ValueNotifier<String> tower = ValueNotifier<String>('Tower 1');

  static void set({required String flatName, required String towerName}) {
    flat.value = flatName;
    tower.value = towerName;
  }
}
