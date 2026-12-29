import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../features/auth/data/auth_models.dart';
import '../../../../features/auth/data/auth_session_store.dart';
import '../../../../features/auth/presentation/pages/admin_access_denied_page.dart';
import '../../../../routes/app_routes.dart';
import '../../accounts/presentation/pages/society_admin_accounts_page.dart';
import '../../admin_files/presentation/pages/society_admin_admin_files_page.dart';
import '../../amenity_event/presentation/pages/society_admin_amenity_event_page.dart';
import '../../ads/presentation/pages/society_admin_ads_page.dart';
import '../../ads/data/society_admin_ads_models.dart';
import '../../ads/data/society_admin_ads_repository.dart';
import '../../announcements/presentation/pages/society_admin_announcements_page.dart';
import '../../asset_inventory/presentation/pages/society_admin_asset_inventory_page.dart';
import '../../bank_cash/presentation/pages/society_admin_bank_cash_page.dart';
import '../../community_forms/presentation/pages/society_admin_community_forms_page.dart';
import '../../community_rules/presentation/pages/society_admin_community_rules_page.dart';
import '../../construction/presentation/pages/society_admin_construction_page.dart';
import '../../expense/presentation/pages/society_admin_expense_page.dart';
import '../../gatekeeper/presentation/pages/society_admin_gatekeeper_page.dart';
import '../../helpdesk/presentation/pages/society_admin_helpdesk_page.dart';
import '../../income/presentation/pages/society_admin_income_page.dart';
import '../../parking/presentation/pages/society_admin_parking_page.dart';
import '../../pets/presentation/pages/society_admin_pets_page.dart';
import '../../data/society_admin_api.dart';
import '../../../opinion_poll/presentation/society_admin_opinion_poll_page.dart';
import '../../profile/data/society_admin_profile_repository.dart';
import '../../profile/presentation/pages/society_admin_profile_page.dart';
import '../../reports/presentation/pages/society_admin_reports_page.dart';
import '../../staff_manager/presentation/pages/society_admin_staff_manager_page.dart';
import '../../units_users/presentation/pages/units_users_page.dart';
import '../../vendor_master/presentation/pages/society_admin_vendor_master_page.dart';
import '../../profile/presentation/pages/society_admin_project_switcher_page.dart';
import '../../../notifications/data/firebase_push_service.dart';
import '../../../notifications/presentation/notification_inbox_page.dart';

const _societyAdminModules = <_SocietyAdminModule>[
  _SocietyAdminModule(
    id: _ModuleId.gatekeeper,
    category: 'Operations',
    title: 'Gatekeeper',
    subtitle: 'Visitor logs, move requests, incidents, and patrol reports',
    icon: Icons.shield_outlined,
    accessKey: 'gatekeeper',
  ),
  _SocietyAdminModule(
    id: _ModuleId.staffManager,
    category: 'Operations',
    title: 'Staff Manager',
    subtitle: 'Add, view, and edit site and resident staff',
    icon: Icons.badge_outlined,
    accessKey: 'staff',
  ),
  _SocietyAdminModule(
    id: _ModuleId.amenityEvent,
    category: 'Operations',
    title: 'Amenity & Event',
    subtitle: 'View society amenities and community events',
    icon: Icons.celebration_outlined,
    accessKey: 'amenity',
  ),
  _SocietyAdminModule(
    id: _ModuleId.communityRules,
    category: 'Community',
    title: 'Rules & Violations',
    subtitle: 'View community rules and recorded violations',
    icon: Icons.gavel_outlined,
    accessKey: 'community-rules',
  ),
  _SocietyAdminModule(
    id: _ModuleId.communityForms,
    category: 'Community',
    title: 'Community Forms',
    subtitle: 'View forms, submitted responses, and reference documents',
    icon: Icons.assignment_outlined,
    accessKey: 'community-forms',
  ),
  _SocietyAdminModule(
    id: _ModuleId.ads,
    category: 'Community',
    title: 'Ads',
    subtitle: 'View admin, member, and popup banners',
    icon: Icons.campaign_outlined,
    accessKey: 'ads',
  ),
  _SocietyAdminModule(
    id: _ModuleId.announcements,
    category: 'Community',
    title: 'Announcement',
    subtitle: 'Add, view, and edit community announcements',
    icon: Icons.announcement_outlined,
    accessKey: 'announcements',
  ),
  _SocietyAdminModule(
    id: _ModuleId.opinionPoll,
    category: 'Community',
    title: 'Opinion Poll',
    subtitle: 'Create polls and review resident responses',
    icon: Icons.poll_outlined,
    accessKey: 'opinion-poll',
  ),
  _SocietyAdminModule(
    id: _ModuleId.construction,
    category: 'Property',
    title: 'Construction Update',
    subtitle: 'Construction progress and update history',
    icon: Icons.construction_rounded,
    accessKey: 'construction',
  ),
  _SocietyAdminModule(
    id: _ModuleId.unitsUsers,
    category: 'Property',
    title: 'Units & Users',
    subtitle: 'Units and residents',
    icon: Icons.apartment_outlined,
    accessKey: 'units-users',
  ),
  _SocietyAdminModule(
    id: _ModuleId.parking,
    category: 'Property',
    title: 'Parking',
    subtitle: 'View parking slots, cars, and bikes',
    icon: Icons.local_parking_outlined,
    accessKey: 'parking',
  ),
  _SocietyAdminModule(
    id: _ModuleId.managePets,
    category: 'Property',
    title: 'Manage Pets',
    subtitle: 'View registered pets across the society',
    icon: Icons.pets_outlined,
    accessKey: 'manage-pets',
  ),
  _SocietyAdminModule(
    id: _ModuleId.assetInventory,
    category: 'Property',
    title: 'Asset & Inventory',
    subtitle: 'View tracked assets, stock balances, and history',
    icon: Icons.inventory_2_outlined,
    accessKey: 'assets',
  ),
  _SocietyAdminModule(
    id: _ModuleId.adminFiles,
    category: 'Property',
    title: 'Admin Files',
    subtitle: 'View common, unit-specific, and project files',
    icon: Icons.folder_open_outlined,
    accessKey: 'admin-files',
  ),
  _SocietyAdminModule(
    id: _ModuleId.income,
    category: 'Back-office',
    title: 'Income',
    subtitle: 'Member dues, receipts, and account statements',
    icon: Icons.account_balance_wallet_outlined,
    accessKey: 'income',
  ),
  _SocietyAdminModule(
    id: _ModuleId.expense,
    category: 'Back-office',
    title: 'Expense',
    subtitle: 'Bills, payments, vendors, and procurement records',
    icon: Icons.receipt_long_rounded,
    accessKey: 'expense',
  ),
  _SocietyAdminModule(
    id: _ModuleId.bankCash,
    category: 'Back-office',
    title: 'Bank & Cash',
    subtitle: 'Account balances and transaction history',
    icon: Icons.account_balance_rounded,
    accessKey: 'bank-cash',
  ),
  _SocietyAdminModule(
    id: _ModuleId.accounts,
    category: 'Back-office',
    title: 'Accounts',
    subtitle: 'Chart of accounts, ledgers, and financial reports',
    icon: Icons.account_tree_outlined,
    accessKey: 'accounts',
  ),
  // _SocietyAdminModule(
  //   id: _ModuleId.vendorMaster,
  //   category: 'Back-office',
  //   title: 'Vendor Master',
  //   subtitle: 'View registered society vendors',
  //   icon: Icons.storefront_outlined,
  // ),
  // _SocietyAdminModule(
  //   id: _ModuleId.adminReports,
  //   category: 'Back-office',
  //   title: 'Admin Reports',
  //   subtitle: 'Open read-only financial, operations, and community reports',
  //   icon: Icons.bar_chart_rounded,
  // ),
  _SocietyAdminModule(
    id: _ModuleId.helpdesk,
    category: 'Support',
    title: 'Helpdesk',
    subtitle: 'Create, view, and edit helpdesk requests',
    icon: Icons.support_agent_rounded,
    accessKey: 'helpdesk',
  ),
  _SocietyAdminModule(
    id: _ModuleId.profile,
    category: 'Support',
    title: 'Profile',
    subtitle: 'View account details and change your password',
    icon: Icons.person_outline_rounded,
    accessKey: null,
  ),
];

const _societyAdminCategories = [
  'Operations',
  'Property',
  'Community',
  'Back-office',
  'Support',
];

class SocietyAdminHomePage extends StatefulWidget {
  const SocietyAdminHomePage({
    super.key,
    this.profileRepository,
    this.adsRepository,
    this.isAdminAccess = false,
    this.assignedModules = const {},
  });

  final SocietyAdminProfileRepository? profileRepository;
  final SocietyAdminAdsRepository? adsRepository;
  final bool isAdminAccess;
  final Set<String> assignedModules;

  @override
  State<SocietyAdminHomePage> createState() => _SocietyAdminHomePageState();
}

class _SocietyAdminHomePageState extends State<SocietyAdminHomePage> {
  final List<Widget?> _tabs = List<Widget?>.filled(5, null);
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabs[0] = _DashboardTab(
      onOpenModule: _openModule,
      onOpenFinance: () => _selectTab(3),
      canAccessModule: _canAccessModule,
      showFinance: _hasFinanceAccess,
      adsRepository: widget.adsRepository,
    );
  }

  bool _canAccessModule(_ModuleId id) {
    if (id == _ModuleId.opinionPoll && widget.isAdminAccess) return false;
    if (!widget.isAdminAccess) return true;
    if (id == _ModuleId.gatekeeper &&
        const {'visitor_entry', 'move-in-out'}
            .any(widget.assignedModules.contains)) {
      return true;
    }
    final module = _societyAdminModules.where((item) => item.id == id);
    if (module.isEmpty) return false;
    final accessKey = module.first.accessKey;
    if (accessKey == null || widget.assignedModules.contains(accessKey)) {
      return true;
    }
    return false;
  }

  Set<SocietyAdminGatekeeperSection>? get _gatekeeperSections {
    if (!widget.isAdminAccess ||
        widget.assignedModules.contains('gatekeeper')) {
      return null;
    }
    return {
      if (widget.assignedModules.contains('visitor_entry'))
        SocietyAdminGatekeeperSection.visitors,
      if (widget.assignedModules.contains('move-in-out'))
        SocietyAdminGatekeeperSection.moveInOut,
    };
  }

  bool get _hasFinanceAccess =>
      !widget.isAdminAccess ||
      const {'income', 'expense', 'bank-cash', 'accounts'}
          .any(widget.assignedModules.contains);

  List<_SocietyAdminModule> get _availableModules => _societyAdminModules
      .where((module) => _canAccessModule(module.id))
      .toList(
        growable: false,
      );

  void _showAccessDenied(String moduleName) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminAccessDeniedPage(moduleName: moduleName),
      ),
    );
  }

  Future<void> _signOut() async {
    await FirebasePushService.instance.onSessionEnded();
    try {
      await SecureAuthSessionStore().clear();
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
      return;
    }

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (_) => false,
    );
  }

  void _selectTab(int index) {
    final deniedModule = switch (index) {
      1 when !_canAccessModule(_ModuleId.helpdesk) => 'Helpdesk',
      2 when !_canAccessModule(_ModuleId.unitsUsers) => 'Units & Users',
      3 when !_hasFinanceAccess => 'Finance',
      _ => null,
    };
    if (deniedModule != null) {
      _showAccessDenied(deniedModule);
      return;
    }
    if (_tabs[index] == null) {
      _tabs[index] = switch (index) {
        0 => _DashboardTab(
            onOpenModule: _openModule,
            onOpenFinance: () => _selectTab(3),
            canAccessModule: _canAccessModule,
            showFinance: _hasFinanceAccess,
            adsRepository: widget.adsRepository,
          ),
        1 => const SocietyAdminHelpdeskPage(showAppBar: false),
        2 => _pageFor(_ModuleId.unitsUsers),
        3 => _FinanceTab(
            onOpenModule: _openModule,
            modules: _availableModules.where(
              (module) => module.category == 'Back-office',
            ),
          ),
        4 => _MoreTab(
            onOpenModule: _openModule,
            onSignOut: _signOut,
            modules: _availableModules,
            profileRepository: widget.profileRepository,
          ),
        _ => const SizedBox.shrink(),
      };
    }
    setState(() => _selectedIndex = index);
  }

  void _openModule(_SocietyAdminModule module) {
    if (!_canAccessModule(module.id)) {
      _showAccessDenied(module.title);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _pageFor(module.id),
      ),
    );
  }

  Widget _pageFor(_ModuleId id) => switch (id) {
        _ModuleId.construction => const SocietyAdminConstructionPage(),
        _ModuleId.unitsUsers => const UnitsUsersPage(),
        _ModuleId.helpdesk => const SocietyAdminHelpdeskPage(),
        _ModuleId.income => const SocietyAdminIncomePage(),
        _ModuleId.expense => const SocietyAdminExpensePage(),
        _ModuleId.bankCash => const SocietyAdminBankCashPage(),
        _ModuleId.accounts => const SocietyAdminAccountsPage(),
        _ModuleId.gatekeeper => SocietyAdminGatekeeperPage(
            visibleSections: _gatekeeperSections,
          ),
        _ModuleId.staffManager => const SocietyAdminStaffManagerPage(),
        _ModuleId.parking => const SocietyAdminParkingPage(),
        _ModuleId.managePets => const SocietyAdminPetsPage(),
        _ModuleId.amenityEvent => const SocietyAdminAmenityEventPage(),
        _ModuleId.communityRules => const SocietyAdminCommunityRulesPage(),
        _ModuleId.communityForms => const SocietyAdminCommunityFormsPage(),
        _ModuleId.ads => const SocietyAdminAdsPage(),
        _ModuleId.assetInventory => const SocietyAdminAssetInventoryPage(),
        _ModuleId.adminFiles => const SocietyAdminAdminFilesPage(),
        _ModuleId.vendorMaster => const SocietyAdminVendorMasterPage(),
        _ModuleId.profile => const SocietyAdminProfilePage(),
        _ModuleId.adminReports => SocietyAdminReportsPage(
            onOpenModule: (moduleId) => _openModule(
              _societyAdminModules.firstWhere(
                (module) => module.id.name == moduleId,
              ),
            ),
          ),
        _ModuleId.announcements => const SocietyAdminAnnouncementsPage(),
        _ModuleId.opinionPoll => const SocietyAdminOpinionPollPage(),
      };

  String get _title => switch (_selectedIndex) {
        0 => 'Dashboard',
        1 => 'Helpdesk',
        2 => 'Units & Users',
        3 => 'Finance',
        _ => 'Profile',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          _title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          const NotificationBellButton(),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          for (final tab in _tabs) tab ?? const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            selectedIcon: Icon(Icons.support_agent_rounded),
            label: 'Helpdesk',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_outlined),
            selectedIcon: Icon(Icons.apartment_rounded),
            label: 'Units',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Finance',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz_rounded),
            selectedIcon: Icon(Icons.more_horiz_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({
    required this.onOpenModule,
    required this.onOpenFinance,
    required this.canAccessModule,
    required this.showFinance,
    this.adsRepository,
  });

  final ValueChanged<_SocietyAdminModule> onOpenModule;
  final VoidCallback onOpenFinance;
  final bool Function(_ModuleId) canAccessModule;
  final bool showFinance;
  final SocietyAdminAdsRepository? adsRepository;

  void _open(_ModuleId id) {
    onOpenModule(_societyAdminModules.firstWhere((module) => module.id == id));
  }

  @override
  Widget build(BuildContext context) {
    final quickActions = <Widget>[
      if (canAccessModule(_ModuleId.gatekeeper))
        _DashboardActionCard(
          title: 'Gatekeeper',
          subtitle: 'Visitors and security',
          icon: Icons.shield_outlined,
          tint: AppColors.blueTint,
          iconColor: AppColors.iconBlue,
          onTap: () => _open(_ModuleId.gatekeeper),
        ),
      if (canAccessModule(_ModuleId.unitsUsers))
        _DashboardActionCard(
          title: 'Units & Users',
          subtitle: 'Homes and residents',
          icon: Icons.apartment_outlined,
          tint: AppColors.primaryTint,
          iconColor: AppColors.primary,
          onTap: () => _open(_ModuleId.unitsUsers),
        ),
      if (canAccessModule(_ModuleId.helpdesk))
        _DashboardActionCard(
          title: 'Helpdesk',
          subtitle: 'Requests and support',
          icon: Icons.support_agent_rounded,
          tint: AppColors.purpleTint,
          iconColor: AppColors.iconPurple,
          onTap: () => _open(_ModuleId.helpdesk),
        ),
      if (canAccessModule(_ModuleId.staffManager))
        _DashboardActionCard(
          title: 'Staff Manager',
          subtitle: 'Staff and records',
          icon: Icons.badge_outlined,
          tint: AppColors.greenTint,
          iconColor: AppColors.iconGreen,
          onTap: () => _open(_ModuleId.staffManager),
        ),
    ];
    final communityActions = <Widget>[
      if (canAccessModule(_ModuleId.construction))
        _DashboardActionCard(
          title: 'Construction',
          subtitle: 'Progress and updates',
          icon: Icons.construction_rounded,
          tint: AppColors.slateTint,
          iconColor: AppColors.iconSlate,
          onTap: () => _open(_ModuleId.construction),
        ),
      if (canAccessModule(_ModuleId.amenityEvent))
        _DashboardActionCard(
          title: 'Amenity & Event',
          subtitle: 'Bookings and events',
          icon: Icons.celebration_outlined,
          tint: AppColors.purpleTint,
          iconColor: AppColors.iconPurple,
          onTap: () => _open(_ModuleId.amenityEvent),
        ),
      if (canAccessModule(_ModuleId.announcements))
        _DashboardActionCard(
          title: 'Announcements',
          subtitle: 'Society notices',
          icon: Icons.campaign_outlined,
          tint: AppColors.redTint,
          iconColor: AppColors.iconRed,
          onTap: () => _open(_ModuleId.announcements),
        ),
      if (canAccessModule(_ModuleId.parking))
        _DashboardActionCard(
          title: 'Parking',
          subtitle: 'Slots and vehicles',
          icon: Icons.local_parking_outlined,
          tint: AppColors.blueTint,
          iconColor: AppColors.iconBlue,
          onTap: () => _open(_ModuleId.parking),
        ),
      if (canAccessModule(_ModuleId.managePets))
        _DashboardActionCard(
          title: 'Manage Pets',
          subtitle: 'Registered society pets',
          icon: Icons.pets_outlined,
          tint: AppColors.amberTint,
          iconColor: AppColors.iconAmber,
          onTap: () => _open(_ModuleId.managePets),
        ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        _AdminDashboardAdsSection(repository: adsRepository),
        if (quickActions.isNotEmpty) ...[
          const SizedBox(height: 24),
          const _DashboardSectionHeader(
            title: 'Quick actions',
            subtitle: 'Go straight to the tasks you use most.',
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.8,
            children: quickActions,
          ),
        ],
        if (communityActions.isNotEmpty) ...[
          const SizedBox(height: 24),
          const _DashboardSectionHeader(
            title: 'Manage your community',
            subtitle: 'Property updates and resident services.',
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.8,
            children: communityActions,
          ),
        ],
        if (showFinance) ...[
          const SizedBox(height: 20),
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              key: const ValueKey('admin-dashboard-finance'),
              onTap: onOpenFinance,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: AppColors.accentLight,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Finance centre',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Income, expenses, and accounts',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DashboardSectionHeader extends StatelessWidget {
  const _DashboardSectionHeader({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      );
}

class _AdminDashboardAdsSection extends StatefulWidget {
  const _AdminDashboardAdsSection({this.repository});

  final SocietyAdminAdsRepository? repository;

  @override
  State<_AdminDashboardAdsSection> createState() =>
      _AdminDashboardAdsSectionState();
}

class _AdminDashboardAdsSectionState extends State<_AdminDashboardAdsSection> {
  late final SocietyAdminAdsRepository _repository;
  late final bool _ownsRepository;
  late Future<List<SocietyAdminAdBanner>> _banners;
  final PageController _pageController = PageController();
  Timer? _autoScrollTimer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? SocietyAdminAdsRepository();
    _banners = _loadActiveBanners();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<List<SocietyAdminAdBanner>> _loadActiveBanners() async {
    final banners = await _repository.loadAdminBanners();
    final now = DateTime.now();
    return banners
        .where(
          (banner) =>
              banner.status == 'ACTIVE' &&
              (banner.expiresAt == null || banner.expiresAt!.isAfter(now)),
        )
        .take(6)
        .toList(growable: false);
  }

  void _startAutoScroll(int itemCount) {
    if (itemCount < 2 || _autoScrollTimer != null) return;
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextIndex = (_currentIndex + 1) % itemCount;
      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  void _retry() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    setState(() {
      _currentIndex = 0;
      _banners = _loadActiveBanners();
    });
  }

  Future<void> _openBanner(SocietyAdminAdBanner banner) async {
    final uri = Uri.tryParse(banner.linkUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      _showMessage('This ad link is invalid.');
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showMessage('Could not open this ad.');
    } on PlatformException catch (error) {
      if (mounted) _showMessage('Could not open this ad: ${error.message}');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<SocietyAdminAdBanner>>(
        future: _banners,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _DashboardAdsError(
              message: snapshot.error is SocietyAdminApiException
                  ? (snapshot.error! as SocietyAdminApiException).message
                  : 'Could not load society ads.',
              onRetry: _retry,
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const SizedBox.shrink();
          }

          final banners = snapshot.data!;
          _startAutoScroll(banners.length);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: banners.length,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                    },
                    itemBuilder: (context, index) {
                      final banner = banners[index];
                      return Material(
                        color: AppColors.primaryTint,
                        child: InkWell(
                          onTap: () => _openBanner(banner),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                banner.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(
                                    Icons.campaign_outlined,
                                    color: AppColors.primary,
                                    size: 40,
                                  ),
                                ),
                              ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black54,
                                    ],
                                    stops: [0.45, 1],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black45,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'AD',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 12,
                                right: 12,
                                bottom: 10,
                                child: Text(
                                  banner.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 5,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (banners.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(banners.length, (index) {
                      final isCurrent = index == _currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        height: 6,
                        width: isCurrent ? 20 : 6,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? AppColors.primary
                              : AppColors.lightGrey,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                ),
            ],
          );
        },
      );
}

class _DashboardAdsError extends StatelessWidget {
  const _DashboardAdsError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lightGrey),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.campaign_outlined,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 11,
                ),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
}

class _DashboardActionCard extends StatelessWidget {
  const _DashboardActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.lightGrey),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 32,
                  width: 32,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 17),
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _FinanceTab extends StatelessWidget {
  const _FinanceTab({
    required this.onOpenModule,
    required this.modules,
  });

  final ValueChanged<_SocietyAdminModule> onOpenModule;
  final Iterable<_SocietyAdminModule> modules;

  @override
  Widget build(BuildContext context) {
    return _ModuleDirectory(
      title: 'Finance',
      description: 'View-only financial modules available to your role.',
      modules: modules,
      onOpenModule: onOpenModule,
    );
  }
}

class _MoreTab extends StatelessWidget {
  const _MoreTab({
    required this.onOpenModule,
    required this.onSignOut,
    required this.modules,
    this.profileRepository,
  });

  final ValueChanged<_SocietyAdminModule> onOpenModule;
  final VoidCallback onSignOut;
  final List<_SocietyAdminModule> modules;
  final SocietyAdminProfileRepository? profileRepository;

  void _openProjectSwitcher(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const SocietyAdminProjectSwitcherPage(),
      ),
    );
  }

  void _openChangePassword(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SocietyAdminProfilePage(
          repository: profileRepository,
          openChangePasswordOnOpen: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _SocietyAdminIdentityCard(repository: profileRepository),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Card(
              color: AppColors.white,
              elevation: 0,
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryTint,
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text(
                  'Switch Project',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Choose another assigned society'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openProjectSwitcher(context),
              ),
            ),
          ),
          const SizedBox(height: 20),
          for (final category in _societyAdminCategories)
            if (modules.any((module) => module.category == category)) ...[
              _MoreSectionLabel(category.toUpperCase()),
              const SizedBox(height: 8),
              _MoreMenuGroup(
                modules: modules
                    .where((module) => module.category == category)
                    .toList(growable: false),
                onOpenModule: onOpenModule,
              ),
              const SizedBox(height: 20),
            ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onSignOut,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.error,
                  size: 18,
                ),
                label: const Text(
                  'Sign out',
                  style: TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.error, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

class _SocietyAdminIdentityCard extends StatefulWidget {
  const _SocietyAdminIdentityCard({this.repository});

  final SocietyAdminProfileRepository? repository;

  @override
  State<_SocietyAdminIdentityCard> createState() =>
      _SocietyAdminIdentityCardState();
}

class _SocietyAdminIdentityCardState extends State<_SocietyAdminIdentityCard> {
  late final SocietyAdminProfileRepository _repository;
  late final bool _ownsRepository;
  late Future<SocietyAdminProfile> _profile;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? SocietyAdminProfileRepository();
    _profile = _repository.load();
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    final future = _repository.load();
    setState(() {
      _profile = future;
    });
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _changePhoto() async {
    if (_uploadingPhoto) return;

    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null || !mounted) return;

      setState(() => _uploadingPhoto = true);
      await _repository.uploadProfilePhoto(file);
      if (!mounted) return;
      final refreshedProfile = _repository.load();
      setState(() {
        _profile = refreshedProfile;
      });
      _showMessage('Profile photo updated.');
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Could not open the photo picker.');
      }
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<SocietyAdminProfile>(
        future: _profile,
        builder: (context, snapshot) {
          final profile = snapshot.data;
          final error = snapshot.error;
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.name ??
                            (error == null
                                ? 'Loading profile...'
                                : 'Profile unavailable'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                          letterSpacing: 0.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (profile != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.apartment_rounded,
                                  size: 13,
                                  color: AppColors.grey,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    profile.buildingName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.grey,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${profile.role.replaceAll('_', ' ')} account',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        )
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );

  Widget _profileAvatarContent(SocietyAdminProfile? profile) {
    final photoUrl = profile?.profilePhotoUrl;
    if (photoUrl != null && Uri.tryParse(photoUrl)?.scheme == 'https') {
      return ClipOval(
        child: Image.network(
          photoUrl,
          width: 60,
          height: 60,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.person_rounded,
            color: AppColors.primary,
            size: 32,
          ),
        ),
      );
    }
    return const Icon(
      Icons.person_rounded,
      color: AppColors.primary,
      size: 32,
    );
  }
}

class _MoreSectionLabel extends StatelessWidget {
  const _MoreSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.grey,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _MoreMenuGroup extends StatelessWidget {
  const _MoreMenuGroup({
    required this.modules,
    required this.onOpenModule,
  });

  final List<_SocietyAdminModule> modules;
  final ValueChanged<_SocietyAdminModule> onOpenModule;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            for (var index = 0; index < modules.length; index++) ...[
              _MoreMenuTile(
                module: modules[index],
                onTap: () => onOpenModule(modules[index]),
              ),
              if (index < modules.length - 1)
                const Divider(
                  height: 1,
                  thickness: 0.8,
                  color: AppColors.lightGrey,
                  indent: 56,
                  endIndent: 16,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MoreMenuTile extends StatelessWidget {
  const _MoreMenuTile({
    required this.module,
    required this.onTap,
  });

  final _SocietyAdminModule module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                color: AppColors.slateTint,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(module.icon, color: AppColors.primary, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.grey,
              size: 12,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleDirectory extends StatelessWidget {
  const _ModuleDirectory({
    required this.title,
    required this.description,
    required this.modules,
    required this.onOpenModule,
  });

  final String title;
  final String description;
  final Iterable<_SocietyAdminModule> modules;
  final ValueChanged<_SocietyAdminModule> onOpenModule;

  @override
  Widget build(BuildContext context) {
    final visibleModules = modules.toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          description,
          style: const TextStyle(color: AppColors.grey, height: 1.4),
        ),
        const SizedBox(height: 18),
        if (visibleModules.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 8, top: 6),
            child: Text(
              'Back-office',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final module in visibleModules)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ModuleTile(
                module: module,
                onTap: () => onOpenModule(module),
              ),
            ),
        ],
      ],
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.module,
    required this.onTap,
  });

  final _SocietyAdminModule module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 6,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(module.icon, color: AppColors.primary),
        ),
        title: Text(
          module.title,
          style: const TextStyle(
            color: AppColors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            module.subtitle,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

enum _ModuleId {
  construction,
  unitsUsers,
  helpdesk,
  income,
  expense,
  bankCash,
  accounts,
  gatekeeper,
  staffManager,
  parking,
  managePets,
  amenityEvent,
  communityRules,
  communityForms,
  ads,
  assetInventory,
  adminFiles,
  vendorMaster,
  profile,
  adminReports,
  announcements,
  opinionPoll,
}

class _SocietyAdminModule {
  const _SocietyAdminModule({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accessKey,
  });

  final _ModuleId id;
  final String category;
  final String title;
  final String subtitle;
  final IconData icon;
  final String? accessKey;
}
