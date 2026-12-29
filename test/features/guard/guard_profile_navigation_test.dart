import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/guard/presentation/widgets/guard_tabs.dart';

void main() {
  testWidgets('profile opens Directory and Move In/Out shortcuts',
      (tester) async {
    var directoryOpened = 0;
    var moveInOutOpened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardProfileTab(
            shift: null,
            profile: const AuthProfile(
              key: 'guard',
              role: 'GUARD',
              label: 'Society',
              sublabel: 'Security',
            ),
            gateName: 'Main Gate',
            onLockShift: null,
            onSignOut: () {},
            signingOut: false,
            onOpenDirectory: () => directoryOpened++,
            onOpenMoveInOut: () => moveInOutOpened++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Directory'));
    await tester.tap(find.text('Move In/Out'));

    expect(directoryOpened, 1);
    expect(moveInOutOpened, 1);
  });
}
