import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/more_tab.dart';
import 'package:jinanam_property_member/features/unit_details/presentation/pages/resident_unit_details_page.dart';

void main() {
  testWidgets(
    'Personal Information opens Unit Details without a separate menu item',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: MoreTab()));

      expect(find.text('Unit Details'), findsNothing);
      await tester.ensureVisible(find.text('Personal Information'));
      await tester.tap(find.text('Personal Information'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ResidentUnitDetailsPage), findsOneWidget);
      expect(find.text('Unit Details'), findsOneWidget);
    },
  );
}
