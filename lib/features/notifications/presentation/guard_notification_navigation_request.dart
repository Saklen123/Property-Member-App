import 'package:flutter/foundation.dart';

class GuardNotificationNavigationRequest {
  GuardNotificationNavigationRequest._();

  static final ValueNotifier<int> _visitorTabRequests = ValueNotifier(0);

  static ValueListenable<int> get visitorTabRequests => _visitorTabRequests;

  static void openVisitorTab() {
    _visitorTabRequests.value++;
  }

  static void acknowledgeVisitorTabRequest() {
    _visitorTabRequests.value = 0;
  }
}
