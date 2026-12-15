import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/amenity_event/data/amenity_event_models.dart';
import 'package:jinanam_property_member/features/society_admin/amenity_event/data/society_admin_amenity_event_models.dart';
import 'package:jinanam_property_member/features/society_admin/amenity_event/data/society_admin_amenity_event_repository.dart';
import 'package:jinanam_property_member/features/society_admin/amenity_event/presentation/pages/society_admin_amenity_event_page.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/pets/data/society_admin_pets_repository.dart';
import 'package:jinanam_property_member/features/society_admin/pets/presentation/pages/society_admin_pets_page.dart';
import 'package:jinanam_property_member/features/pets/data/pet_models.dart';

void main() {
  testWidgets('Manage Pets shows society-wide pet and owner details',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
          home: SocietyAdminPetsPage(repository: _FakePetsRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bella'), findsOneWidget);
    expect(find.text('Owner: Anita Rao'), findsOneWidget);
    expect(find.text('Residence: JiNANAM A-101'), findsOneWidget);
    expect(find.text('Add Pet'), findsNothing);
  });

  testWidgets('Amenity & Event shows amenities and events without edit actions',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminAmenityEventPage(
          repository: _FakeAmenityEventRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clubhouse'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.text('Annual Gathering'), findsOneWidget);
    expect(find.text('PUBLISHED'), findsOneWidget);
  });
}

class _FakePetsRepository extends SocietyAdminPetsRepository {
  _FakePetsRepository()
      : super(
          api: SocietyAdminApi(
            client: MockClient((_) async => http.Response('{}', 200)),
          ),
        );

  @override
  Future<List<SocietyAdminRegisteredPet>> loadPets() async => [
        const SocietyAdminRegisteredPet(
          pet: ResidentPet(
            id: 'pet-1',
            unitId: 'unit-1',
            name: 'Bella',
            breed: 'Labrador',
            species: 'Dog',
            color: 'Golden',
            gender: 'FEMALE',
            dob: '2024-01-01',
            vaccinated: true,
            info: null,
            photoUrl: null,
            photoPublicId: null,
            vaccinationCertUrl: null,
            vaccinationCertPublicId: null,
            adoptionCertUrl: null,
            adoptionCertPublicId: null,
            neuterCertUrl: null,
            neuterCertPublicId: null,
          ),
          ownerName: 'Anita Rao',
          residenceAddress: 'JiNANAM A-101',
        ),
      ];

  @override
  void close() {}
}

class _FakeAmenityEventRepository extends SocietyAdminAmenityEventRepository {
  _FakeAmenityEventRepository()
      : super(
          api: SocietyAdminApi(
            client: MockClient((_) async => http.Response('{}', 200)),
          ),
        );

  @override
  Future<SocietyAdminAmenityEventData> loadData() async =>
      SocietyAdminAmenityEventData(
        amenities: [
          const ResidentAmenity(
            id: 'amenity-1',
            name: 'Clubhouse',
            description: 'Community hall',
            paid: false,
            ratePerPersonPerHourMinor: 0,
            bookingMode: 'EXCLUSIVE',
            capacity: 1,
            slotMinutes: 60,
            bookingDays: [true, true, true, true, true, true, true],
            availableDays: [true, true, true, true, true, true, true],
            openTime: '08:00',
            closeTime: '22:00',
            advanceBookingDays: 30,
            active: true,
          ),
        ],
        events: [
          SocietyAdminEvent(
            id: 'event-1',
            title: 'Annual Gathering',
            description: 'Community celebration',
            amenityName: 'Clubhouse',
            startsAt: DateTime.utc(2026, 12, 20, 10),
            endsAt: DateTime.utc(2026, 12, 20, 13),
            status: 'PUBLISHED',
            billing: 'SOCIETY_HOSTED',
            hostUnitLabel: null,
            ticketPriceMinor: 0,
            invitedCount: 80,
            acceptedCount: 42,
            declinedCount: 2,
            guestCount: 55,
          ),
        ],
      );

  @override
  void close() {}
}
