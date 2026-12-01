import 'package:flutter/material.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/home_selection/presentation/pages/resident_unit_switcher_page.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/selected_flat.dart';
import '../../../../features/announcements/presentation/pages/resident_announcements_page.dart';
import '../../../../features/community_rules/presentation/pages/resident_community_rules_page.dart';
import '../../../../features/community_forms/presentation/pages/resident_community_forms_page.dart';
import '../../../../features/file_manager/presentation/pages/resident_file_manager_page.dart';
import '../../../../features/amenity_event/presentation/pages/resident_amenity_event_page.dart';
import '../../../../features/helpdesk/presentation/pages/my_helpdesk_requests_page.dart';
import '../../../../features/parking/presentation/pages/resident_parking_page.dart';
import '../../../../features/pets/presentation/pages/manage_pets_page.dart';
import '../../../../features/staff_manager/presentation/pages/resident_staff_manager_page.dart';
import '../../../../features/unit_details/presentation/pages/resident_unit_details_page.dart';
import '../../../../features/visitors/presentation/pages/resident_visitors_page.dart';
import '../../../../routes/app_routes.dart';

import 'account_deletion_page.dart';
import 'construction_updates_page.dart';

class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  void _openUnitSwitcher(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentUnitSwitcherPage(),
      ),
    );
  }

  void _openHelpdesk(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MyHelpdeskRequestsPage(),
      ),
    );
  }

  void _openAnnouncements(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentAnnouncementsPage(),
      ),
    );
  }

  void _openStaffManager(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentStaffManagerPage(),
      ),
    );
  }

  void _openParking(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentParkingPage(),
      ),
    );
  }

  void _openManagePets(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ManagePetsPage(),
      ),
    );
  }

  void _openUnitDetails(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentUnitDetailsPage(),
      ),
    );
  }

  void _openAmenityEvents(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentAmenityEventPage(),
      ),
    );
  }

  void _openCommunityRules(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentCommunityRulesPage(),
      ),
    );
  }

  void _openCommunityForms(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentCommunityFormsPage(),
      ),
    );
  }

  void _openFileManager(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentFileManagerPage(),
      ),
    );
  }

  void _openVisitors(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ResidentVisitorsPage(),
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
        title: const Text(
          'Profile',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),

            // ================= PROFILE CARD =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 60,
                      width: 60,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryTint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Resident Member',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.black,
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 5),
                          ValueListenableBuilder<String>(
                            valueListenable: SelectedFlat.tower,
                            builder: (context, tower, _) {
                              return ValueListenableBuilder<String>(
                                valueListenable: SelectedFlat.flat,
                                builder: (context, flat, __) {
                                  return Row(
                                    children: [
                                      const Icon(
                                        Icons.home_rounded,
                                        size: 12,
                                        color: AppColors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$tower • Unit $flat',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.grey,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ================= SWITCH UNIT =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: InkWell(
                onTap: () => _openUnitSwitcher(context),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.25),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 38,
                        width: 38,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.swap_horiz_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Switch Unit',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              'Manage another assigned unit',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 22),

            // ================= ACCOUNT =================
            const _SectionLabel('ACCOUNT'),
            const SizedBox(height: 8),
            _menuGroup([
              _MenuItem(
                icon: Icons.person_outline_rounded,
                label: 'Personal Information',
                onTap: () {},
              ),
              _MenuItem(
                icon: Icons.lock_outline_rounded,
                label: 'Change Password',
                onTap: () {},
              ),
              _MenuItem(
                icon: Icons.notifications_none_rounded,
                label: 'Notifications',
                onTap: () {},
              ),
            ]),

            const SizedBox(height: 20),

            // ================= ACTIVITY =================
            const _SectionLabel('ACTIVITY'),
            const SizedBox(height: 8),
            _menuGroup([
              _MenuItem(
                icon: Icons.assignment_outlined,
                label: 'My Requests',
                onTap: () => _openHelpdesk(context),
              ),
              _MenuItem(
                icon: Icons.people_outline,
                label: 'My Visitors',
                onTap: () => _openVisitors(context),
              ),
              _MenuItem(
                icon: Icons.event_note_outlined,
                label: 'Amenity & Event',
                onTap: () => _openAmenityEvents(context),
              ),
              _MenuItem(
                icon: Icons.campaign_outlined,
                label: 'Announcements',
                onTap: () => _openAnnouncements(context),
              ),
              _MenuItem(
                icon: Icons.groups_outlined,
                label: 'Staff Manager',
                onTap: () => _openStaffManager(context),
              ),
              _MenuItem(
                icon: Icons.local_parking_outlined,
                label: 'Parking',
                onTap: () => _openParking(context),
              ),
              _MenuItem(
                icon: Icons.pets_outlined,
                label: 'Manage Pets',
                onTap: () => _openManagePets(context),
              ),
              _MenuItem(
                icon: Icons.apartment_outlined,
                label: 'Unit Details',
                onTap: () => _openUnitDetails(context),
              ),
              _MenuItem(
                icon: Icons.rule_folder_outlined,
                label: 'Rules & Violations',
                onTap: () => _openCommunityRules(context),
              ),
              _MenuItem(
                icon: Icons.description_outlined,
                label: 'Community Forms',
                onTap: () => _openCommunityForms(context),
              ),
              _MenuItem(
                icon: Icons.folder_open_outlined,
                label: 'File Manager',
                onTap: () => _openFileManager(context),
              ),
              _MenuItem(
                icon: Icons.construction_rounded,
                label: 'Construction Updates',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ConstructionUpdatesPage(),
                    ),
                  );
                },
              ),
            ]),

            const SizedBox(height: 20),

            // ================= SUPPORT =================
            const _SectionLabel('SUPPORT'),
            const SizedBox(height: 8),
            _menuGroup([
              _MenuItem(
                icon: Icons.help_outline_rounded,
                label: 'Help & Support',
                onTap: () => _openHelpdesk(context),
              ),
              _MenuItem(
                icon: Icons.privacy_tip_outlined,
                label: 'Privacy Policy',
                onTap: () {},
              ),
              _MenuItem(
                icon: Icons.info_outline_rounded,
                label: 'About JiNANAM',
                onTap: () {},
              ),
            ]),

            const SizedBox(height: 22),

            // ================= DELETE ACCOUNT =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AccountDeletionPage(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.redTint.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.error.withOpacity(0.35),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 38,
                        width: 38,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Delete Account',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Permanently remove your account',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ================= LOGOUT =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await SecureAuthSessionStore().clear();
                    } on AuthException catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error.message)),
                      );
                      return;
                    }
                    if (!context.mounted) return;
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.login,
                      (_) => false,
                    );
                  },
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  label: const Text(
                    'Logout',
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

            Center(
              child: Text(
                'Version 1.0.0',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.grey.withOpacity(0.7),
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuGroup(List<_MenuItem> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: List.generate(items.length, (i) {
            final item = items[i];
            final isLast = i == items.length - 1;
            return Column(
              children: [
                _MenuTile(
                  icon: item.icon,
                  label: item.label,
                  onTap: item.onTap,
                ),
                if (!isLast)
                  const Divider(
                    height: 1,
                    thickness: 0.8,
                    color: AppColors.lightGrey,
                    indent: 56,
                    endIndent: 16,
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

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

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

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
              child: Icon(icon, color: AppColors.primary, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.black,
                  letterSpacing: 0.1,
                ),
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
