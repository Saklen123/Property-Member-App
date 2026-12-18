import 'package:flutter_test/flutter_test.dart';
import 'package:jinanam_property_member/features/amenity_event/presentation/pages/resident_amenity_event_page.dart';
import 'package:jinanam_property_member/features/announcements/presentation/pages/resident_announcements_page.dart';
import 'package:jinanam_property_member/features/notifications/presentation/notification_navigation.dart';
import 'package:jinanam_property_member/features/society_admin/amenity_event/presentation/pages/society_admin_amenity_event_page.dart';
import 'package:jinanam_property_member/features/society_admin/gatekeeper/presentation/pages/society_admin_gatekeeper_page.dart';
import 'package:jinanam_property_member/features/visitors/presentation/resident_visitor_filter.dart';

void main() {
  test('maps resident and admin routes within the active role', () {
    final residentAnnouncements = notificationDestinationForRoute(
      '/resident/announcements',
      currentRole: 'RESIDENT',
    );
    expect(
      residentAnnouncements?.page,
      isA<ResidentAnnouncementsPage>(),
    );

    final residentEvents = notificationDestinationForRoute(
      '/resident/amenity-event?tab=event',
      currentRole: 'RESIDENT',
    );
    expect(residentEvents?.page, isA<ResidentAmenityEventPage>());
    expect(
      (residentEvents!.page as ResidentAmenityEventPage).initialTabIndex,
      1,
    );

    final adminEvents = notificationDestinationForRoute(
      '/modules/amenity?tab=Event',
      currentRole: 'SOCIETY_ADMIN',
    );
    expect(adminEvents?.page, isA<SocietyAdminAmenityEventPage>());
    expect(
      (adminEvents!.page as SocietyAdminAmenityEventPage).initialTabIndex,
      1,
    );

    expect(
      notificationDestinationForRoute(
        '/guard/visitor-in',
        currentRole: 'SOCIETY_ADMIN',
      )?.page,
      isA<SocietyAdminGatekeeperPage>(),
    );
    final guardVisitors = notificationDestinationForRoute(
      '/guard/visitor-in',
      currentRole: 'GUARD',
    );
    expect(guardVisitors, isNotNull);
    expect(guardVisitors?.page, isNull);
    expect(guardVisitors?.residentTab, isNull);
    expect(guardVisitors?.openGuardVisitors, isTrue);
    expect(
      notificationDestinationForRoute(
        '/guard/visitor-in',
        currentRole: 'RESIDENT',
      )?.residentTab,
      2,
    );
  });

  test('routes visitor notifications to their matching visitor filter', () {
    final pendingFollowUp = notificationDestinationForRoute(
      '/resident/visitors',
      currentRole: 'RESIDENT',
      notificationTitle: 'Urgent: Visitor Request Follow-Up: FHF',
    );
    expect(
      pendingFollowUp?.visitorFilter,
      ResidentVisitorFilter.pendingApproval,
    );

    final visitorAtGate = notificationDestinationForRoute(
      '/resident/visitors',
      currentRole: 'RESIDENT',
      notificationTitle: 'Visitor at Gate: FHF',
    );
    expect(
      visitorAtGate?.visitorFilter,
      ResidentVisitorFilter.pendingApproval,
    );

    final checkedOut = notificationDestinationForRoute(
      '/resident/visitors',
      currentRole: 'RESIDENT',
      notificationTitle: 'Visitor check-out: FHF',
    );
    expect(checkedOut?.visitorFilter, ResidentVisitorFilter.checkedOut);

    final explicitFilter = notificationDestinationForRoute(
      '/resident/visitors?filter=checkedIn',
      currentRole: 'RESIDENT',
    );
    expect(explicitFilter?.visitorFilter, ResidentVisitorFilter.checkedIn);
  });

  test('root routes reuse the signed-in app shell', () {
    final residentHome = notificationDestinationForRoute(
      '/resident/dashboard',
      currentRole: 'RESIDENT',
    );
    expect(residentHome?.page, isNull);
    expect(residentHome?.residentTab, 0);

    final adminHome = notificationDestinationForRoute(
      '/dashboard',
      currentRole: 'SOCIETY_ADMIN',
    );
    expect(adminHome?.page, isNull);
    expect(adminHome?.residentTab, isNull);

    final adminFromResidentPath = notificationDestinationForRoute(
      '/resident/dashboard',
      currentRole: 'SOCIETY_ADMIN',
    );
    expect(adminFromResidentPath, isNotNull);
    expect(adminFromResidentPath?.page, isNull);
    expect(adminFromResidentPath?.residentTab, isNull);
  });

  test('rejects external destinations', () {
    expect(
      notificationDestinationForRoute('https://example.com/resident'),
      isNull,
    );
  });
}
