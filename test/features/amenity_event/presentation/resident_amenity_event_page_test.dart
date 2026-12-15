import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/amenity_event/data/amenity_event_models.dart';
import 'package:jinanam_property_member/features/amenity_event/data/amenity_event_repository.dart';
import 'package:jinanam_property_member/features/amenity_event/presentation/pages/resident_amenity_event_page.dart';

void main() {
  testWidgets('shows a back button when opened from another page',
      (tester) async {
    final repository = _FakeAmenityEventRepository(
      MockClient((_) async => http.Response('', 500)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => ResidentAmenityEventPage(
                      repository: repository,
                    ),
                  ),
                ),
                child: const Text('Open amenities'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open amenities'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Open amenities'), findsOneWidget);
  });
}

class _FakeAmenityEventRepository extends ResidentAmenityEventRepository {
  _FakeAmenityEventRepository(this.client) : super(client: client);

  final MockClient client;

  @override
  Future<List<ResidentAmenity>> loadAmenities() async => [];

  @override
  Future<List<ResidentAmenityBooking>> loadMyBookings() async => [];

  @override
  Future<List<ResidentCommunityEvent>> loadPublishedEvents() async => [];

  @override
  Future<List<ResidentEventInvitation>> loadMyEventInvitations() async => [];

  @override
  void close() => client.close();
}
