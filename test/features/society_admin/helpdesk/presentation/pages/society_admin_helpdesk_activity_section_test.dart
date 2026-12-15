import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/features/helpdesk/data/helpdesk_repository.dart';
import 'package:jinanam_property_member/features/society_admin/helpdesk/presentation/pages/society_admin_helpdesk_ticket_page.dart';

void main() {
  testWidgets('Activity dropdown expands and collapses the event list',
      (tester) async {
    final event = HelpdeskEvent(
      id: 'event-1',
      eventType: 'CREATED',
      note: null,
      actor: 'Admin',
      createdAt: DateTime(2026, 12, 6, 6, 31),
      attachments: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              SocietyAdminHelpdeskActivitySection(activities: [event]),
            ],
          ),
        ),
      ),
    );

    expect(find.text('1 update'), findsOneWidget);
    expect(find.text('Request created'), findsNothing);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Request created'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Request created'), findsNothing);
  });
}
