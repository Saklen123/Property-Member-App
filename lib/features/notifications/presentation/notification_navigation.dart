import 'package:flutter/material.dart';

import '../../../dashboard/presentation/pages/construction_updates_page.dart';
import '../../../dashboard/presentation/pages/main_shell.dart';
import '../../amenity_event/presentation/pages/resident_amenity_event_page.dart';
import '../../announcements/presentation/pages/resident_announcements_page.dart';
import '../../community_forms/presentation/pages/resident_community_forms_page.dart';
import '../../community_rules/presentation/pages/resident_community_rules_page.dart';
import '../../emergency_contacts/presentation/pages/resident_emergency_contacts_page.dart';
import '../../file_manager/presentation/pages/resident_file_manager_page.dart';
import '../../helpdesk/presentation/pages/my_helpdesk_requests_page.dart';
import 'guard_notification_navigation_request.dart';
import '../../parking/presentation/pages/resident_parking_page.dart';
import '../../pets/presentation/pages/manage_pets_page.dart';
import '../../society_admin/amenity_event/presentation/pages/society_admin_amenity_event_page.dart';
import '../../society_admin/announcements/presentation/pages/society_admin_announcements_page.dart';
import '../../society_admin/accounts/presentation/pages/society_admin_accounts_page.dart';
import '../../society_admin/admin_files/presentation/pages/society_admin_admin_files_page.dart';
import '../../society_admin/community_forms/presentation/pages/society_admin_community_forms_page.dart';
import '../../society_admin/community_rules/presentation/pages/society_admin_community_rules_page.dart';
import '../../society_admin/construction/presentation/pages/society_admin_construction_page.dart';
import '../../society_admin/ads/presentation/pages/society_admin_ads_page.dart';
import '../../society_admin/gatekeeper/presentation/pages/society_admin_gatekeeper_page.dart';
import '../../society_admin/helpdesk/presentation/pages/society_admin_helpdesk_page.dart';
import '../../society_admin/income/presentation/pages/society_admin_income_page.dart';
import '../../society_admin/parking/presentation/pages/society_admin_parking_page.dart';
import '../../society_admin/pets/presentation/pages/society_admin_pets_page.dart';
import '../../society_admin/profile/presentation/pages/society_admin_profile_page.dart';
import '../../society_admin/staff_manager/presentation/pages/society_admin_staff_manager_page.dart';
import '../../society_admin/units_users/presentation/pages/units_users_page.dart';
import '../../society_admin/vendor_master/presentation/pages/society_admin_vendor_master_page.dart';
import '../../staff_manager/presentation/pages/resident_staff_manager_page.dart';
import '../../unit_details/presentation/pages/resident_unit_details_page.dart';
import '../../visitors/presentation/resident_visitor_filter.dart';
import '../../visitors/presentation/resident_visitor_filter_navigation_request.dart';

class NotificationRouteTarget {
  const NotificationRouteTarget.currentApp()
      : page = null,
        residentTab = null,
        visitorFilter = null,
        openGuardVisitors = false;
  const NotificationRouteTarget.page(this.page)
      : residentTab = null,
        visitorFilter = null,
        openGuardVisitors = false;
  const NotificationRouteTarget.residentTab(this.residentTab)
      : page = null,
        visitorFilter = null,
        openGuardVisitors = false;
  const NotificationRouteTarget.residentVisitors(this.visitorFilter)
      : page = null,
        residentTab = 2,
        openGuardVisitors = false;
  const NotificationRouteTarget.guardVisitors()
      : page = null,
        residentTab = null,
        visitorFilter = null,
        openGuardVisitors = true;

  final Widget? page;
  final int? residentTab;
  final ResidentVisitorFilter? visitorFilter;
  final bool openGuardVisitors;
}

NotificationRouteTarget? notificationDestinationForRoute(
  String? rawRoute, {
  String? currentRole,
  String? notificationTitle,
  String? notificationType,
  String? visitorStatus,
}) {
  final route = rawRoute?.trim();
  if (route == null || route.isEmpty) return null;

  final uri = Uri.tryParse(route);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;

  final path = uri.path;
  final role = currentRole?.toUpperCase();
  final isResident = role == 'RESIDENT';
  final isGuard = role == 'GUARD';
  final isAdmin = const {
    'PLATFORM_SUPER_ADMIN',
    'ORG_ADMIN',
    'HQ_ADMIN',
    'SOCIETY_ADMIN',
    'MODERATOR',
  }.contains(role);

  if (path == '/resident' ||
      path == '/resident/dashboard' ||
      path == '/dashboard') {
    return isResident
        ? const NotificationRouteTarget.residentTab(0)
        : const NotificationRouteTarget.currentApp();
  }

  if (isGuard) {
    if (path.startsWith('/guard/') ||
        path.startsWith('/gatekeeper/') ||
        path == '/resident/visitors') {
      return const NotificationRouteTarget.guardVisitors();
    }
    return null;
  }

  if (isAdmin) {
    if (role != 'SOCIETY_ADMIN') {
      if (path.startsWith('/guard/') ||
          path.startsWith('/gatekeeper/') ||
          path == '/resident/visitors') {
        return const NotificationRouteTarget.currentApp();
      }
      return null;
    }

    final page = switch (path) {
      '/guard/visitor-in' ||
      '/guard/visitor-out' ||
      '/gatekeeper/visitor-entry' ||
      '/resident/visitors' =>
        const SocietyAdminGatekeeperPage(),
      '/admin/amenity-event' ||
      '/modules/amenity' ||
      '/resident/amenity-event' =>
        SocietyAdminAmenityEventPage(
          initialTabIndex:
              uri.queryParameters['tab']?.toLowerCase() == 'event' ? 1 : 0,
        ),
      '/resident/announcements' => const SocietyAdminAnnouncementsPage(),
      '/resident/unit-details' || '/units' => const UnitsUsersPage(),
      '/resident/accounts' => const SocietyAdminAccountsPage(),
      '/resident/parking' => const SocietyAdminParkingPage(),
      '/resident/manage-pets' ||
      '/modules/manage-pets' =>
        const SocietyAdminPetsPage(),
      '/resident/staff-manager' ||
      '/staff/site' ||
      '/staff/setup' =>
        const SocietyAdminStaffManagerPage(),
      '/resident/construction' ||
      '/resident/construction-update' =>
        const SocietyAdminConstructionPage(),
      '/resident/community-rules' => const SocietyAdminCommunityRulesPage(),
      '/resident/community-forms' => const SocietyAdminCommunityFormsPage(),
      '/resident/documents' ||
      '/modules/admin-files' =>
        const SocietyAdminAdminFilesPage(),
      '/resident/helpdesk' ||
      '/helpdesk/open' ||
      '/helpdesk/closed' ||
      '/setup-profile/support-tickets' =>
        const SocietyAdminHelpdeskPage(),
      '/resident/offers' => const SocietyAdminAdsPage(),
      '/resident/emergency-contacts' ||
      '/modules/setup-profile/emergency-contacts' =>
        const SocietyAdminProfilePage(),
      '/vendors' => const SocietyAdminVendorMasterPage(),
      '/income/non-member-income' => const SocietyAdminIncomePage(),
      _ => null,
    };
    if (page != null) return NotificationRouteTarget.page(page);
    if (path.startsWith('/modules/') ||
        path.startsWith('/admin/') ||
        path.startsWith('/staff/') ||
        path.startsWith('/units/') ||
        path.startsWith('/helpdesk/') ||
        path == '/access-control') {
      return const NotificationRouteTarget.currentApp();
    }
    return null;
  }

  if (!isResident) return null;

  if (path == '/resident/accounts') {
    return const NotificationRouteTarget.residentTab(1);
  }
  if (path == '/resident/visitors' ||
      path.startsWith('/guard/') ||
      path.startsWith('/gatekeeper/')) {
    return NotificationRouteTarget.residentVisitors(
      _visitorFilterFromNotification(
        uri,
        title: notificationTitle,
        type: notificationType,
        status: visitorStatus,
      ),
    );
  }

  final page = switch (path) {
    '/resident/announcements' => const ResidentAnnouncementsPage(),
    '/resident/amenity-event' => ResidentAmenityEventPage(
        initialTabIndex:
            uri.queryParameters['tab']?.toLowerCase() == 'event' ? 1 : 0,
      ),
    '/resident/unit-details' => const ResidentUnitDetailsPage(),
    '/resident/parking' => const ResidentParkingPage(),
    '/resident/manage-pets' || '/modules/manage-pets' => const ManagePetsPage(),
    '/resident/staff-manager' => const ResidentStaffManagerPage(),
    '/resident/construction' ||
    '/resident/construction-update' =>
      const ConstructionUpdatesPage(),
    '/resident/community-rules' =>
      const ResidentCommunityRulesPage(isLoginGate: false),
    '/resident/community-forms' => const ResidentCommunityFormsPage(),
    '/resident/emergency-contacts' => const ResidentEmergencyContactsPage(),
    '/resident/documents' ||
    '/modules/admin-files' =>
      const ResidentFileManagerPage(),
    '/resident/helpdesk' => const MyHelpdeskRequestsPage(),
    '/resident/offers' => null,
    '/modules/amenity' => ResidentAmenityEventPage(
        initialTabIndex:
            uri.queryParameters['tab']?.toLowerCase() == 'event' ? 1 : 0,
      ),
    _ => null,
  };
  if (page != null) return NotificationRouteTarget.page(page);
  if (path.startsWith('/resident/')) {
    return const NotificationRouteTarget.currentApp();
  }
  return null;
}

ResidentVisitorFilter _visitorFilterFromNotification(
  Uri uri, {
  String? title,
  String? type,
  String? status,
}) {
  final requestedFilter = uri.queryParameters['filter'] ??
      uri.queryParameters['visitorFilter'] ??
      uri.queryParameters['tab'];
  switch (requestedFilter?.trim().toLowerCase().replaceAll('_', '-')) {
    case 'all':
      return ResidentVisitorFilter.all;
    case 'pending':
    case 'pending-approval':
    case 'pendingapproval':
      return ResidentVisitorFilter.pendingApproval;
    case 'checked-in':
    case 'checkedin':
    case 'current-in':
    case 'inside':
      return ResidentVisitorFilter.checkedIn;
    case 'checked-out':
    case 'checkedout':
    case 'checkout':
    case 'current-out':
      return ResidentVisitorFilter.checkedOut;
    case 'pre-approved':
    case 'preapproved':
    case 'expected':
      return ResidentVisitorFilter.preApproved;
  }

  final normalizedStatus = status?.trim().toUpperCase();
  if (normalizedStatus == 'PENDING_APPROVAL' || normalizedStatus == 'PENDING') {
    return ResidentVisitorFilter.pendingApproval;
  }
  if (normalizedStatus == 'CHECKED_OUT' || normalizedStatus == 'CHECKEDOUT') {
    return ResidentVisitorFilter.checkedOut;
  }
  if (normalizedStatus == 'CHECKED_IN' ||
      normalizedStatus == 'INSIDE' ||
      normalizedStatus == 'APPROVED') {
    return ResidentVisitorFilter.checkedIn;
  }

  final notificationText = '${type ?? ''} ${title ?? ''}'.toLowerCase();
  if (notificationText.contains('check-out') ||
      notificationText.contains('checked out') ||
      notificationText.contains('checkout')) {
    return ResidentVisitorFilter.checkedOut;
  }
  if (notificationText.contains('follow-up') ||
      notificationText.contains('follow up') ||
      notificationText.contains('at gate')) {
    return ResidentVisitorFilter.pendingApproval;
  }
  if (notificationText.contains('pre-approved') ||
      notificationText.contains('request approved')) {
    return ResidentVisitorFilter.checkedIn;
  }
  return ResidentVisitorFilter.all;
}

void navigateToNotificationTarget(
  NavigatorState navigator,
  NotificationRouteTarget target,
) {
  if (target.openGuardVisitors) {
    GuardNotificationNavigationRequest.openVisitorTab();
  }

  final visitorFilter = target.visitorFilter;
  if (visitorFilter != null) {
    ResidentVisitorFilterNavigationRequest.openFilter(visitorFilter);
  }

  final residentTab = target.residentTab;
  if (residentTab != null) MainShell.navigateToTab(residentTab);

  final page = target.page;
  if (page != null) {
    navigator.push<void>(MaterialPageRoute<void>(builder: (_) => page));
    return;
  }
  navigator.popUntil((route) => route.isFirst);
}
