import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/data/units_users_models.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/data/units_users_repository.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/presentation/pages/resident_form_page.dart';

void main() {
  testWidgets('requires a mobile number and displays a country code selector',
      (tester) async {
    final repository = SocietyAdminUnitsUsersRepository();
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentFormPage(
          repository: repository,
          units: const [
            SocietyAdminUnit(
              id: 'unit-1',
              blockId: 'block-1',
              blockName: 'A',
              number: '0501',
              floor: 5,
              areaSqft: null,
              unitType: null,
              unitCategory: 'FLAT',
              owners: [],
            ),
          ],
        ),
      ),
    );

    expect(find.text('+91'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add resident'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your mobile number.'), findsOneWidget);
  });

  testWidgets('allows changing the selected country code', (tester) async {
    final repository = SocietyAdminUnitsUsersRepository();
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentFormPage(
          repository: repository,
          units: const [
            SocietyAdminUnit(
              id: 'unit-1',
              blockId: 'block-1',
              blockName: 'A',
              number: '0501',
              floor: 5,
              areaSqft: null,
              unitType: null,
              unitCategory: 'FLAT',
              owners: [],
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('+91'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('United Arab Emirates'));
    await tester.pumpAndSettle();

    expect(find.text('+971'), findsOneWidget);
  });
}
