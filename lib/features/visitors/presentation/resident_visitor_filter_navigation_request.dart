import 'package:flutter/foundation.dart';

import 'resident_visitor_filter.dart';

class ResidentVisitorFilterNavigationRequest {
  ResidentVisitorFilterNavigationRequest._();

  static final ValueNotifier<int> _requests = ValueNotifier(0);
  static ResidentVisitorFilter? _requestedFilter;

  static ValueListenable<int> get requests => _requests;

  static void openFilter(ResidentVisitorFilter filter) {
    _requestedFilter = filter;
    _requests.value++;
  }

  static ResidentVisitorFilter? consume() {
    final filter = _requestedFilter;
    _requestedFilter = null;
    return filter;
  }
}
