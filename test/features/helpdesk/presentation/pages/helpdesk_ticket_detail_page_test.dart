import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/features/helpdesk/data/helpdesk_repository.dart';
import 'package:jinanam_property_member/features/helpdesk/presentation/pages/helpdesk_ticket_detail_page.dart';

void main() {
  testWidgets('Activity starts collapsed and can be opened and closed',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: const [
              HelpdeskActivitySection(
                events: <HelpdeskEvent>[],
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('No activity yet.'), findsNothing);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();

    expect(find.text('No activity yet.'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();

    expect(find.text('No activity yet.'), findsNothing);
  });
}
