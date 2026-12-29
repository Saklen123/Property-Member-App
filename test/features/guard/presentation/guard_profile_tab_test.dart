import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/guard/presentation/widgets/guard_tabs.dart';

void main() {
  testWidgets('shows the authenticated guard name in the profile card',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardProfileTab(
            shift: null,
            profile: const AuthProfile(
              key: 'guard-profile',
              role: 'GUARD',
              label: 'Green Residency',
              sublabel: 'Security Guard',
            ),
            guardName: 'Ravi Kumar',
            gateName: 'Entry Gate',
            onLockShift: null,
            onSignOut: () {},
            signingOut: false,
          ),
        ),
      ),
    );

    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Security Guard'), findsOneWidget);
  });
}
