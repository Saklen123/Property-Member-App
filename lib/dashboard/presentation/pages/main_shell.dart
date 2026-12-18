import 'package:flutter/material.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/booking_tab.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/more_tab.dart';
import 'package:jinanam_property_member/features/offers/presentation/widgets/resident_popup_ads.dart';
import '../../../../core/constants/app_colors.dart';
import 'account_tab.dart';
import 'home_tab.dart';
import 'visitors_tab.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialTab = 0})
      : assert(initialTab >= 0 && initialTab < 5);

  static final ValueNotifier<int?> _requestedTab = ValueNotifier(null);

  static void navigateToTab(int index) {
    if (index < 0 || index >= 5) {
      throw RangeError.range(index, 0, 4, 'index');
    }
    _requestedTab.value = index;
  }

  final int initialTab;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  int _homeRefreshSignal = 0;
  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    final requestedTab = MainShell._requestedTab.value;
    _currentIndex = requestedTab ?? widget.initialTab;
    MainShell._requestedTab.value = null;
    MainShell._requestedTab.addListener(_handleTabRequest);
    _tabs = [
      HomeTab(
        onOpenAccounts: () => _selectTab(1),
        refreshSignal: _homeRefreshSignal,
      ),
      const AccountsTab(),
      const VisitorsTab(),
      const BookingsTab(),
      const MoreTab(),
    ];
  }

  void _handleTabRequest() {
    final requestedTab = MainShell._requestedTab.value;
    if (requestedTab == null) return;
    MainShell._requestedTab.value = null;
    if (!mounted) return;
    _selectTab(requestedTab);
  }

  void _selectTab(int index) {
    setState(() {
      _currentIndex = index;
      if (index == 0) _homeRefreshSignal++;
    });
  }

  @override
  void dispose() {
    MainShell._requestedTab.removeListener(_handleTabRequest);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          IndexedStack(
            index: _currentIndex,
            children: _tabs,
          ),
          const ResidentPopupAds(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: _selectTab,
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppColors.white,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.grey,
            selectedLabelStyle: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 11.5),
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet_outlined),
                activeIcon: Icon(Icons.account_balance_wallet_rounded),
                label: 'Accounts',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.people_outline),
                activeIcon: Icon(Icons.people_rounded),
                label: 'Visitors',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.event_note_outlined),
                activeIcon: Icon(Icons.event_note_rounded),
                label: 'Bookings',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.more_horiz_outlined),
                activeIcon: Icon(Icons.more_horiz_rounded),
                label: 'More',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
