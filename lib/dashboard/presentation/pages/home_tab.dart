import 'dart:async';
import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/state/selected_flat.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/widgets/section_header.dart';
import 'package:jinanam_property_member/features/announcements/presentation/pages/resident_announcement_detail_page.dart';
import 'package:jinanam_property_member/features/announcements/presentation/pages/resident_announcements_page.dart';
import 'package:jinanam_property_member/features/announcements/presentation/widgets/home_announcements_section.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/construction_updates_page.dart';
import 'package:jinanam_property_member/features/home_selection/presentation/pages/resident_unit_switcher_page.dart';
import 'package:jinanam_property_member/features/offers/presentation/widgets/home_offers_section.dart';
import 'package:jinanam_property_member/features/staff_manager/data/staff_manager_repository.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_models.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_repository.dart';
import '../../../../core/constants/app_colors.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final PageController _pageController = PageController();
  final VisitorsRepository _visitorsRepository = VisitorsRepository();
  final StaffManagerRepository _staffManagerRepository =
      StaffManagerRepository();
  int _currentAd = 0;
  Timer? _adTimer;
  ResidentVisitorSummary? _visitorSummary;
  String? _visitorSummaryError;
  bool _isLoadingVisitorSummary = true;
  List<ResidentStaffMember>? _residentStaff;
  String? _staffSummaryError;
  bool _isLoadingStaffSummary = true;

  final List<String> _ads = const [
    'assets/ad.webp',
    'assets/ad2.webp',
    'assets/ad3.webp',
  ];

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
    _loadVisitorSummary();
    _loadStaffSummary();
  }

  void _startAutoScroll() {
    _adTimer?.cancel();
    _adTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_currentAd + 1) % _ads.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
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

  void _openUnitSwitcher() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ResidentUnitSwitcherPage(),
      ),
    );
  }

  @override
  void dispose() {
    _adTimer?.cancel();
    _pageController.dispose();
    _visitorsRepository.close();
    _staffManagerRepository.close();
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
          child: ValueListenableBuilder<String>(
            valueListenable: SelectedFlat.flat,
            builder: (context, flat, _) {
              return ValueListenableBuilder<String>(
                valueListenable: SelectedFlat.tower,
                builder: (context, tower, __) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Hi, Resident',
                        style: TextStyle(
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
                              '$tower • Unit $flat',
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
            // ================= AD SLIDER =================
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(
                children: [
                  SizedBox(
                    height: 150,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _ads.length,
                      onPageChanged: (i) {
                        setState(() => _currentAd = i);
                        _startAutoScroll();
                      },
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              _ads[index],
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) =>
                                  Container(
                                decoration: BoxDecoration(
                                  color: AppColors.primaryTint,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.image_outlined,
                                  color: AppColors.primary,
                                  size: 40,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_ads.length, (i) {
                      final active = i == _currentAd;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        height: 6,
                        width: active ? 20 : 6,
                        decoration: BoxDecoration(
                          color:
                              active ? AppColors.primary : AppColors.lightGrey,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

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
                  const _QuickAction(
                    label: 'Raise Complaint',
                    icon: Icons.report_problem_outlined,
                    color: AppColors.iconRed,
                    bg: AppColors.redTint,
                  ),
                  const _QuickAction(
                    label: 'Book Amenity',
                    icon: Icons.event_available_outlined,
                    color: AppColors.primary,
                    bg: AppColors.primaryTint,
                  ),
                  const _QuickAction(
                    label: 'Invite Visitor',
                    icon: Icons.person_add_alt_1_outlined,
                    color: AppColors.iconPurple,
                    bg: AppColors.purpleTint,
                  ),
                  const _QuickAction(
                    label: 'Emergency',
                    icon: Icons.phone_in_talk_outlined,
                    color: AppColors.iconAmber,
                    bg: AppColors.amberTint,
                  ),
                ],
              ),
            ),

            // ================= OVERVIEW =================
            const SectionHeader(title: 'Overview'),
            const Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: const [
                  Expanded(
                    child: _CompactStat(
                      label: 'Requests',
                      value: '1',
                      icon: Icons.inbox_outlined,
                      color: AppColors.iconBlue,
                      bg: AppColors.blueTint,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _CompactStat(
                      label: 'Violations',
                      value: '0',
                      icon: Icons.gavel_rounded,
                      color: AppColors.iconRed,
                      bg: AppColors.redTint,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _CompactStat(
                      label: 'Forms',
                      value: '0',
                      icon: Icons.assignment_outlined,
                      color: AppColors.iconAmber,
                      bg: AppColors.amberTint,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 10),

            _buildVisitorOverview(),
            const SizedBox(height: 10),
            _buildStaffOverview(),

            // ================= MAINTENANCE =================
            const SectionHeader(title: 'Maintenance'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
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
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Outstanding',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '₹ 4,250',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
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

  const _CompactStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
