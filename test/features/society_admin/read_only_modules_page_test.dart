import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/gatekeeper/data/society_admin_gatekeeper_repository.dart';
import 'package:jinanam_property_member/features/society_admin/gatekeeper/presentation/pages/society_admin_move_in_out_page.dart';
import 'package:jinanam_property_member/features/society_admin/parking/data/society_admin_parking_models.dart';
import 'package:jinanam_property_member/features/society_admin/parking/data/society_admin_parking_repository.dart';
import 'package:jinanam_property_member/features/society_admin/parking/presentation/pages/society_admin_parking_page.dart';

void main() {
  testWidgets('Move In/Out shows active requests and web actions',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminMoveInOutPage(
          repository: _FakeMoveInOutRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Anita Rao'), findsOneWidget);
    expect(find.text('APPROVED'), findsOneWidget);
    expect(find.text('Schedule'), findsOneWidget);
    await tester.tap(find.text('Initiate Move Out'));
    await tester.pumpAndSettle();
    expect(find.text('A · 101'), findsOneWidget);
    expect(find.text('ALLOWED'), findsOneWidget);
    await tester.tap(find.text('Pending Move Out'));
    await tester.pumpAndSettle();
    expect(find.text('B · 202'), findsOneWidget);
    await tester.tap(find.text('Moved Out'));
    await tester.pumpAndSettle();
    expect(find.text('C · 303'), findsOneWidget);
  });

  testWidgets('Parking displays slots and bikes without edit actions',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
          home: SocietyAdminParkingPage(repository: _FakeParkingRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Slot 12'), findsOneWidget);
    expect(find.text('ASSIGNED'), findsOneWidget);
    await tester.tap(find.text('Bikes'));
    await tester.pumpAndSettle();
    expect(find.text('KA01CD5678'), findsOneWidget);
    expect(find.text('REGISTERED'), findsOneWidget);
  });
}

class _FakeMoveInOutRepository extends SocietyAdminGatekeeperRepository {
  _FakeMoveInOutRepository()
      : super(
          api: SocietyAdminApi(
            client: MockClient((_) async => http.Response('{}', 200)),
          ),
        );

  @override
  Future<SocietyGatekeeperMoveInOut> loadMoveInOut() async =>
      const SocietyGatekeeperMoveInOut(
        moveIns: [
          SocietyGatekeeperMoveIn(
            id: 'move-in-1',
            name: 'Anita Rao',
            blockName: 'A',
            unitNumber: '101',
            moveInDate: '2026-12-01',
            approved: true,
            trackerStatus: 'APPROVED',
            scheduledMoveInAt: null,
            finalVerifiedAt: null,
          ),
        ],
        moveOuts: [
          SocietyGatekeeperMoveOut(
            unitId: 'unit-1',
            unitLabel: 'A · 101',
            primaryContactName: 'Anita Rao',
            billToPartyName: 'Anita Rao',
            hasDues: false,
            allowed: true,
            allowedAt: null,
            movedOutAt: null,
            nocStatus: null,
          ),
        ],
      );

  @override
  Future<SocietyGatekeeperMoveInOutDashboard> loadMoveInOutDashboard() async =>
      const SocietyGatekeeperMoveInOutDashboard(
        activeMoveIns: [
          SocietyGatekeeperMoveIn(
            id: 'move-in-1',
            name: 'Anita Rao',
            blockName: 'A',
            unitNumber: '101',
            moveInDate: '2026-12-01',
            approved: true,
            trackerStatus: 'APPROVED',
            scheduledMoveInAt: null,
            finalVerifiedAt: null,
          ),
        ],
        moveInHistory: [],
        moveOuts: [
          SocietyGatekeeperMoveOut(
            unitId: 'unit-1',
            unitLabel: 'A · 101',
            primaryContactName: 'Anita Rao',
            billToPartyName: 'Anita Rao',
            hasDues: false,
            allowed: true,
            allowedAt: null,
            movedOutAt: null,
            nocStatus: null,
          ),
        ],
        pendingMoveOuts: [
          SocietyGatekeeperPendingMoveOut(
            slNo: 1,
            unitId: 'unit-2',
            unitLabel: 'B · 202',
            initiatedDate: '2026-12-02',
          ),
        ],
        movedOuts: [
          SocietyGatekeeperMovedOut(
            slNo: 2,
            unitId: 'unit-3',
            unitLabel: 'C · 303',
            movedOutDate: '2026-12-03',
          ),
        ],
        moveOutSummary: SocietyGatekeeperMoveOutSummary(
          totalAmountDue: null,
          totalExcessPaymentsAndIncentives: null,
          net: null,
          totalDefaulters: null,
          paidIntimationsCount: 0,
        ),
      );

  @override
  void close() {}
}

class _FakeParkingRepository extends SocietyAdminParkingRepository {
  _FakeParkingRepository()
      : super(
          api: SocietyAdminApi(
            client: MockClient((_) async => http.Response('{}', 200)),
          ),
        );

  @override
  Future<SocietyAdminParkingData> loadParking() async =>
      const SocietyAdminParkingData(
        floors: [
          SocietyAdminParkingFloor(
            id: 'floor-1',
            code: 'P1',
            label: 'Parking Floor 1',
            slotCount: 1,
          ),
        ],
        slots: [
          SocietyAdminParkingSlot(
            id: 'slot-1',
            floorId: 'floor-1',
            floorLabel: 'Parking Floor 1',
            slotNo: '12',
            comment: null,
            assignment: SocietyAdminParkingAssignment(
              id: 'assignment-1',
              unitId: 'unit-1',
              unitLabel: '101',
              memberName: 'Anita Rao',
              residentName: 'Anita Rao',
              vehicleNo: 'KA01AB1234',
              vehicleType: '4_WHEELER',
              stickerNo: 'ST-1',
              makeModel: 'Sedan',
              color: 'White',
              rfid: 'RFID-1',
              fromDate: null,
              toDate: null,
              comment: null,
            ),
          ),
        ],
        bikes: [
          SocietyAdminParkingBike(
            id: 'bike-1',
            floorId: 'floor-1',
            floorLabel: 'Parking Floor 1',
            unitId: 'unit-2',
            unitLabel: '102',
            memberName: 'Kiran Das',
            vehicleNo: 'KA01CD5678',
            makeModel: 'Scooter',
            color: 'Blue',
            stickerNo: 'ST-2',
            rfid: 'RFID-2',
            comment: null,
          ),
        ],
      );

  @override
  void close() {}
}
