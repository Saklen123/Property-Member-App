import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/resident_registration_repository.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/resident_signup_page.dart';

void main() {
  testWidgets('signup form builds with no selected society or unit', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => http.Response(jsonEncode([]), 200),
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentSignupPage(
          repository: ResidentRegistrationRepository(
            client: client,
            baseUrl: Uri.parse('https://api.example.com/api'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Create Resident Account'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });
}
