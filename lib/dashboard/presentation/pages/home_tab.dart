import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/state/selected_flat.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/widgets/section_header.dart';
import 'package:jinanam_property_member/features/accounts/data/accounts_repository.dart';
import 'package:jinanam_property_member/features/announcements/presentation/pages/resident_announcement_detail_page.dart';
import 'package:jinanam_property_member/features/announcements/presentation/pages/resident_announcements_page.dart';
import 'package:jinanam_property_member/features/announcements/presentation/widgets/home_announcements_section.dart';
import 'package:jinanam_property_member/features/amenity_event/presentation/pages/resident_amenity_event_page.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/construction_updates_page.dart';
import 'package:jinanam_property_member/features/emergency_contacts/presentation/pages/resident_emergency_contacts_page.dart';
import 'package:jinanam_property_member/features/community_forms/presentation/pages/resident_community_forms_page.dart';
import 'package:jinanam_property_member/features/community_rules/presentation/pages/resident_community_rules_page.dart';
import 'package:jinanam_property_member/features/helpdesk/presentation/pages/my_helpdesk_requests_page.dart';
import 'package:jinanam_property_member/features/helpdesk/presentation/pages/new_helpdesk_request_page.dart';
import 'package:jinanam_property_member/features/home_selection/presentation/pages/resident_unit_switcher_page.dart';
import 'package:jinanam_property_member/features/staff_manager/data/staff_manager_repository.dart';
import 'package:jinanam_property_member/features/staff_manager/presentation/pages/resident_staff_manager_page.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_models.dart';
import 'package:jinanam_property_member/features/visitors/presentation/pages/resident_visitors_page.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_repository.dart';
import 'package:jinanam_property_member/features/auth/data/resident_profile_repository.dart';
import 'package:jinanam_property_member/features/offers/presentation/widgets/home_offers_section.dart';
import '../../../../core/constants/app_colors.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.onOpenAccounts});

  final VoidCallback onOpenAccounts;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final VisitorsRepository _visitorsRepository = VisitorsRepository();
  final StaffManagerRepository _staffManagerRepository =
      StaffManagerRepository();
  final ResidentProfileRepository _profileRepository =
      ResidentProfileRepository();
  final AccountsRepository _accountsRepository = AccountsRepository();
  ResidentVisitorSummary? _visitorSummary;
  String? _visitorSummaryError;
  bool _isLoadingVisitorSummary = true;
  List<ResidentStaffMember>? _residentStaff;
  String? _staffSummaryError;
  bool _isLoadingStaffSummary = true;
  int? _outstandingMinor;
  String? _outstandingError;
  bool _isLoadingOutstanding = true;

  @override
  void initState() {
    super.initState();
    _loadVisitorSummary();
    _loadStaffSummary();
    _loadResidentProfile();
    _loadOutstandingBalance();
  }

  Future<void> _loadResidentProfile() async {
    try {
      await _profileRepository.load();
    } on ResidentProfileException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  void _openAnnouncements() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ResidentAnnouncementsPage(),
      ),
    );
  }

  void _openAnnouncement(String id) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResidentAnnouncementDetailPage(id: id),
      ),
    );
  }

  void _openConstructionUpdates() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ConstructionUpdatesPage(),
      ),
    );
  }

  void _openNewHelpdeskRequest() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewHelpdeskRequestPage(),
      ),
    );
  }

  void _openHelpdeskRequests() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const MyHelpdeskRequestsPage(),
      ),
    );
  }

  void _openCommunityRules() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ResidentCommunityRulesPage(),
      ),
    );
  }

  void _openCommunityForms() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ResidentCommunityFormsPage(),
      ),
    );
  }

  void _openAmenityEvents() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ResidentAmenityEventPage(),
      ),
    );
  }

  void _openVisitors({
    ResidentVisitorFilter filter = ResidentVisitorFilter.all,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResidentVisitorsPage(initialFilter: filter),
      ),
    );
  }

  void _openStaffManager({
    ResidentStaffStatusFilter statusFilter = ResidentStaffStatusFilter.all,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ResidentStaffManagerPage(initialStatusFilter: statusFilter),
      ),
    );
  }

  void _openEmergencyContacts() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ResidentEmergencyContactsPage(),
      ),
    );
  }

  void _openUnitSwitcher() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ResidentUnitSwitcherPage(),
      ),
    );
  }

  @override
  void dispose() {
    _visitorsRepository.close();
    _staffManagerRepository.close();
    _profileRepository.close();
    _accountsRepository.close();
    super.dispose();
  }

  Future<void> _loadVisitorSummary() async {
    setState(() {
      _isLoadingVisitorSummary = true;
      _visitorSummaryError = null;
    });
    try {
      final data = await _visitorsRepository.loadVisitors();
      if (!mounted) return;
      setState(() {
        _visitorSummary = data.summary;
        _isLoadingVisitorSummary = false;
      });
    } on VisitorsException catch (error) {
      if (!mounted) return;
      setState(() {
        _visitorSummaryError = error.message;
        _isLoadingVisitorSummary = false;
      });
    }
  }

  Future<void> _loadStaffSummary() async {
    setState(() {
      _isLoadingStaffSummary = true;
      _staffSummaryError = null;
    });
    try {
      final staff = await _staffManagerRepository.loadMyStaff();
      if (!mounted) return;
      setState(() {
        _residentStaff = staff
            .where((member) => member.category == 'RESIDENT_STAFF')
            .toList(growable: false);
        _isLoadingStaffSummary = false;
      });
    } on StaffManagerException catch (error) {
      if (!mounted) return;
      setState(() {
        _staffSummaryError = error.message;
        _isLoadingStaffSummary = false;
      });
    }
  }

  Future<void> _loadOutstandingBalance() async {
    setState(() {
      _isLoadingOutstanding = true;
      _outstandingError = null;
    });
    try {
      final invoices = await _accountsRepository.loadInvoices();
      if (!mounted) return;
      setState(() {
        _outstandingMinor = invoices
            .where((invoice) => !invoice.voided)
            .fold<int>(0, (total, invoice) => total + invoice.outstandingMinor);
        _isLoadingOutstanding = false;
      });
    } on AccountsException catch (error) {
      if (!mounted) return;
      setState(() {
        _outstandingError = error.message;
        _isLoadingOutstanding = false;
      });
    }
  }

  String _formatMoney(int minorUnits) =>
      '₹${(minorUnits / 100).toStringAsFixed(2)}';

  Widget _buildVisitorOverview() {
    if (_isLoadingVisitorSummary) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: 72,
          child: Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final error = _visitorSummaryError;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Could not load visitor overview: $error',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadVisitorSummary,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final summary = _visitorSummary;
    if (summary == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          'Visitor overview is unavailable.',
          style: TextStyle(color: AppColors.grey, fontSize: 12),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _CompactStat(
              label: 'Total Visitors',
              value: '${summary.total}',
              icon: Icons.people_outline_rounded,
              color: AppColors.iconBlue,
              bg: AppColors.blueTint,
              onTap: _openVisitors,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _CompactStat(
              label: 'Current In',
              value: '${summary.currentIn}',
              icon: Icons.login_rounded,
              color: AppColors.iconGreen,
              bg: AppColors.greenTint,
              onTap: () => _openVisitors(
                filter: ResidentVisitorFilter.checkedIn,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _CompactStat(
              label: 'Current Out',
              value: '${summary.currentOut}',
              icon: Icons.logout_rounded,
              color: AppColors.iconSlate,
              bg: AppColors.slateTint,
              onTap: () => _openVisitors(
                filter: ResidentVisitorFilter.checkedOut,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffOverview() {
    if (_isLoadingStaffSummary) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: 72,
          child: Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final error = _staffSummaryError;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Could not load staff overview: $error',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadStaffSummary,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final staff = _residentStaff;
    if (staff == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          'Staff overview is unavailable.',
          style: TextStyle(color: AppColors.grey, fontSize: 12),
        ),
      );
    }
    final activeCount =
        staff.where((member) => member.status == 'ACTIVE').length;
    final inactiveCount = staff.length - activeCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _CompactStat(
              label: 'Total Staff',
              value: '${staff.length}',
              icon: Icons.groups_2_outlined,
              color: AppColors.iconBlue,
              bg: AppColors.blueTint,
              onTap: _openStaffManager,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _CompactStat(
              label: 'Active',
              value: '$activeCount',
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.iconGreen,
              bg: AppColors.greenTint,
              onTap: () => _openStaffManager(
                statusFilter: ResidentStaffStatusFilter.active,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _CompactStat(
              label: 'Inactive',
              value: '$inactiveCount',
              icon: Icons.pause_circle_outline_rounded,
              color: AppColors.iconSlate,
              bg: AppColors.slateTint,
              onTap: () => _openStaffManager(
                statusFilter: ResidentStaffStatusFilter.inactive,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 20,
        toolbarHeight: 68,
        title: InkWell(
          onTap: _openUnitSwitcher,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedBuilder(
            animation: Listenable.merge([
              SelectedFlat.residentName,
              SelectedFlat.unitSummary,
            ]),
            builder: (context, _) {
              final residentName = SelectedFlat.residentName.value.trim();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    residentName.isEmpty ? 'Hi' : 'Hi, $residentName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.2,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          SelectedFlat.unitSummary.value,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.white70,
                            letterSpacing: 0.1,
                            height: 1.2,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.expand_more_rounded,
                        color: Colors.white70,
                        size: 17,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        actions: [
          // ---------- Notifications ----------
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () {
                  // Navigator.push(
                  //   context,
                  //   MaterialPageRoute(
                  //     builder: (_) => const NotificationsPage(),
                  //   ),
                  // );
                },
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  size: 23,
                  color: Colors.white,
                ),
                tooltip: 'Notifications',
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  height: 9,
                  width: 9,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HomeOffersSection(),

            // ================= QUICK ACTIONS =================
            const SectionHeader(title: 'Quick Actions'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.6,
                children: [
                  _QuickAction(
                    label: 'Construction Updates',
                    icon: Icons.construction_rounded,
                    color: AppColors.primary,
                    bg: AppColors.primaryTint,
                    onTap: _openConstructionUpdates,
                  ),
                  _QuickAction(
                    label: 'Raise Complaint',
                    icon: Icons.report_problem_outlined,
                    color: AppColors.iconRed,
                    bg: AppColors.redTint,
                    onTap: _openNewHelpdeskRequest,
                  ),
                  _QuickAction(
                    label: 'Book Amenity',
                    icon: Icons.event_available_outlined,
                    color: AppColors.primary,
                    bg: AppColors.primaryTint,
                    onTap: _openAmenityEvents,
                  ),
                  _QuickAction(
                    label: 'Invite Visitor',
                    icon: Icons.person_add_alt_1_outlined,
                    color: AppColors.iconPurple,
                    bg: AppColors.purpleTint,
                    onTap: _openVisitors,
                  ),
                  _QuickAction(
                    label: 'Emergency',
                    icon: Icons.phone_in_talk_outlined,
                    color: AppColors.iconAmber,
                    bg: AppColors.amberTint,
                    onTap: _openEmergencyContacts,
                  ),
                ],
              ),
            ),

            // ================= OVERVIEW =================
            const SectionHeader(title: 'Overview'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _CompactStat(
                      label: 'Requests',
                      value: '1',
                      icon: Icons.inbox_outlined,
                      color: AppColors.iconBlue,
                      bg: AppColors.blueTint,
                      onTap: _openHelpdeskRequests,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CompactStat(
                      label: 'Violations',
                      value: '0',
                      icon: Icons.gavel_rounded,
                      color: AppColors.iconRed,
                      bg: AppColors.redTint,
                      onTap: _openCommunityRules,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CompactStat(
                      label: 'Forms',
                      value: '0',
                      icon: Icons.assignment_outlined,
                      color: AppColors.iconAmber,
                      bg: AppColors.amberTint,
                      onTap: _openCommunityForms,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            _buildVisitorOverview(),
            const SizedBox(height: 10),
            _buildStaffOverview(),

            // ================= MAINTENANCE =================
            const SectionHeader(title: 'Maintenance'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: InkWell(
                onTap: widget.onOpenAccounts,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 42,
                        width: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: AppColors.primary,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Outstanding',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isLoadingOutstanding
                                  ? 'Loading...'
                                  : _outstandingError != null
                                      ? 'Unavailable'
                                      : _formatMoney(_outstandingMinor ?? 0),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.black,
                              ),
                            ),
                            if (_outstandingError != null)
                              TextButton(
                                onPressed: _loadOutstandingBalance,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 28),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('Retry'),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Pay',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ================= ANNOUNCEMENTS =================
            SectionHeader(
              title: 'Announcements',
              actionText: 'See all',
              onAction: _openAnnouncements,
            ),
            HomeAnnouncementsSection(
              onOpenAnnouncement: _openAnnouncement,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Compact widgets ----------

class _CompactStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback? onTap;

  const _CompactStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 30,
              width: 30,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
                height: 1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback? onTap;

  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.black,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
