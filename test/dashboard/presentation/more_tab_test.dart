import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/more_tab.dart';

void main() {
  testWidgets('opens the change password form from the account menu', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MoreTab()),
    );

    final changePassword = find.text('Change Password');
    await tester.ensureVisible(changePassword);
    await tester.tap(changePassword);
    await tester.pumpAndSettle();

    expect(find.text('Update your password'), findsOneWidget);
    expect(find.text('Current password'), findsOneWidget);
    expect(find.text('New password'), findsOneWidget);
    expect(find.text('Confirm new password'), findsOneWidget);
  });
}
