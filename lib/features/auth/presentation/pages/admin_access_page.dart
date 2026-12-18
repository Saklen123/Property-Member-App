import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../features/notifications/data/firebase_push_service.dart';
import '../../../../features/society_admin/ads/data/society_admin_ads_repository.dart';
import '../../../../features/society_admin/presentation/pages/society_admin_home_page.dart';
import '../../../../features/society_admin/profile/data/society_admin_profile_repository.dart';
import '../../../../routes/app_routes.dart';
import '../../data/admin_access_repository.dart';
import '../../data/auth_models.dart';
import '../../data/auth_session_store.dart';

class AdminAccessPage extends StatefulWidget {
  const AdminAccessPage({
    super.key,
    this.repository,
    this.profileRepository,
    this.adsRepository,
  });

  final AdminAccessRepository? repository;
  final SocietyAdminProfileRepository? profileRepository;
  final SocietyAdminAdsRepository? adsRepository;

  @override
  State<AdminAccessPage> createState() => _AdminAccessPageState();
}

class _AdminAccessPageState extends State<AdminAccessPage> {
  late final AdminAccessRepository _repository;
  late final bool _ownsRepository;
  late Future<Set<String>> _assignedModules;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? AdminAccessRepository();
    _assignedModules = _repository.loadAssignedModules();
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  void _retry() {
    setState(() => _assignedModules = _repository.loadAssignedModules());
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

  @override
  Widget build(BuildContext context) => FutureBuilder<Set<String>>(
        future: _assignedModules,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return SocietyAdminHomePage(
              isAdminAccess: true,
              assignedModules: snapshot.data!,
              profileRepository: widget.profileRepository,
              adsRepository: widget.adsRepository,
            );
          }
          if (snapshot.hasError) {
            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: AppBar(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                title: const Text('Admin App Access'),
                actions: [
                  IconButton(
                    tooltip: 'Sign out',
                    onPressed: _signOut,
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ],
              ),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: AppColors.error,
                        size: 52,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Access Denied',
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        snapshot.error is AdminAccessException
                            ? (snapshot.error! as AdminAccessException).message
                            : 'Could not verify your Admin App access.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.grey,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        },
      );
}
