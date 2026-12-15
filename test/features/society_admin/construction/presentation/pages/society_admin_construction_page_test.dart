import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/construction_updates_page.dart';
import 'package:jinanam_property_member/features/society_admin/construction/presentation/pages/society_admin_construction_page.dart';

void main() {
  testWidgets('uses the resident construction UI in Society Admin mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: SocietyAdminConstructionPage()),
    );

    final constructionPage = tester.widget<ConstructionUpdatesPage>(
      find.byType(ConstructionUpdatesPage),
    );
    expect(constructionPage.societyAdminMode, isTrue);
    expect(find.text('Construction Updates'), findsOneWidget);
  });
}
