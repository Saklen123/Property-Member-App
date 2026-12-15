import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/presentation/pages/society_admin_home_page.dart';
import 'package:jinanam_property_member/features/society_admin/staff_manager/data/society_admin_staff_manager_repository.dart';
import 'package:jinanam_property_member/features/society_admin/staff_manager/data/staff_manager_models.dart';
import 'package:jinanam_property_member/features/society_admin/staff_manager/presentation/pages/society_admin_staff_manager_page.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/data/units_users_models.dart';

void main() {
  testWidgets('shows Staff Manager as Society Admin quick access', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: SocietyAdminHomePage()),
    );

    for (final module in [
      'Staff Manager',
      'Move In/Out',
      'Parking',
      'Manage Pets',
      'Amenity & Event',
    ]) {
      var attempts = 0;
      while (find.text(module).evaluate().isEmpty && attempts < 12) {
        await tester.drag(
          find.byType(ListView).first,
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();
        attempts++;
      }
      expect(find.text(module), findsOneWidget);
    }
  });

  testWidgets('lists staff by category and opens the add staff form',
      (tester) async {
    final repository = _FakeStaffRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminStaffManagerPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Staff Manager'), findsOneWidget);
    expect(find.text('Anita Rao'), findsOneWidget);
    expect(find.text('Site Staff'), findsOneWidget);

    await tester.tap(find.text('Add Staff'));
    await tester.pumpAndSettle();
    expect(find.text('Add Site Staff'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resident Staff'));
    await tester.pumpAndSettle();
    expect(repository.lastCategory, SocietyAdminStaffCategory.residentStaff);
    expect(find.text('Kiran Das'), findsOneWidget);

    await tester.tap(find.text('Add Staff'));
    await tester.pumpAndSettle();
    expect(find.text('Add Resident Staff'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('staff-unit-selector-')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey('staff-unit-selector-')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A · 101').last);
    await tester.pumpAndSettle();
    expect(find.text('A · 101'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('staff-unit-selector-unit-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('B · 202').last);
    await tester.pumpAndSettle();
    expect(find.text('A · 101'), findsOneWidget);
    expect(find.text('B · 202'), findsOneWidget);
  });
}

class _FakeStaffRepository extends SocietyAdminStaffManagerRepository {
  _FakeStaffRepository()
      : super(
          api: SocietyAdminApi(
            client: MockClient(
              (_) async => http.Response('{}', 200),
            ),
          ),
        );

  SocietyAdminStaffCategory? lastCategory;

  @override
  Future<List<SocietyAdminStaffMember>> loadMembers(
    SocietyAdminStaffCategory category,
  ) async {
    lastCategory = category;
    return switch (category) {
      SocietyAdminStaffCategory.siteStaff => [_siteStaff],
      SocietyAdminStaffCategory.residentStaff => [_residentStaff],
    };
  }

  @override
  Future<List<SocietyAdminUnit>> loadUnits() async => [_unit, _secondUnit];

  @override
  void close() {}
}

const _siteStaff = SocietyAdminStaffMember(
  id: 'staff-site',
  code: 'S001',
  name: 'Anita Rao',
  category: SocietyAdminStaffCategory.siteStaff,
  status: SocietyAdminStaffStatus.active,
  employmentType: 'PERMANENT',
  startDate: '2025-01-15',
  documentCount: 0,
  designation: 'Security',
  phone: '+919876543210',
);

const _residentStaff = SocietyAdminStaffMember(
  id: 'staff-resident',
  code: 'S002',
  name: 'Kiran Das',
  category: SocietyAdminStaffCategory.residentStaff,
  status: SocietyAdminStaffStatus.active,
  employmentType: 'PERMANENT',
  startDate: '2025-03-01',
  documentCount: 0,
  designation: 'Driver',
  unitId: 'unit-1',
  unitNumber: '101',
  unitBlockName: 'A',
  unitIds: ['unit-1'],
  unitNumbers: ['101'],
  unitBlockNames: ['A'],
);

const _unit = SocietyAdminUnit(
  id: 'unit-1',
  blockId: 'block-1',
  blockName: 'A',
  number: '101',
  floor: 1,
  areaSqft: 1000,
  unitType: '2BHK',
  unitCategory: 'RESIDENTIAL',
  owners: [],
);

const _secondUnit = SocietyAdminUnit(
  id: 'unit-2',
  blockId: 'block-2',
  blockName: 'B',
  number: '202',
  floor: 2,
  areaSqft: 1200,
  unitType: '3BHK',
  unitCategory: 'RESIDENTIAL',
  owners: [],
);
