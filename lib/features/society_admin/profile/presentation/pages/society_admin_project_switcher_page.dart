import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../auth/data/auth_models.dart';
import '../../../../../routes/app_routes.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_project_repository.dart';

class SocietyAdminProjectSwitcherPage extends StatefulWidget {
  const SocietyAdminProjectSwitcherPage({
    super.key,
    this.repository,
  });

  final SocietyAdminProjectRepository? repository;

  @override
  State<SocietyAdminProjectSwitcherPage> createState() =>
      _SocietyAdminProjectSwitcherPageState();
}

class _SocietyAdminProjectSwitcherPageState
    extends State<SocietyAdminProjectSwitcherPage> {
  late final SocietyAdminProjectRepository _repository;
  late Future<SocietyAdminProjectOptions> _projects;
  String? _switchingProfileKey;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminProjectRepository();
    _projects = _repository.loadProjects();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadProjects();
    setState(() => _projects = future);
    try {
      await future;
    } on SocietyAdminApiException {
      // FutureBuilder displays the request error and retry action.
    }
  }

  Future<void> _switchTo(
    AuthProfile profile,
    AuthProfile activeProfile,
  ) async {
    if (profile.key == activeProfile.key || _switchingProfileKey != null) {
      return;
    }

    setState(() => _switchingProfileKey = profile.key);
    try {
      await _repository.switchProject(profile);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.societyAdmin,
        (_) => false,
      );
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      setState(() => _switchingProfileKey = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Switch Project',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<SocietyAdminProjectOptions>(
        future: _projects,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _ProjectLoadError(
              message: snapshot.error is SocietyAdminApiException
                  ? (snapshot.error! as SocietyAdminApiException).message
                  : 'Could not load your projects.',
              onRetry: _reload,
            );
          }
          final projects = snapshot.data;
          if (projects == null) {
            return _ProjectLoadError(
              message: 'No project information was returned.',
              onRetry: _reload,
            );
          }

          final otherProjects = projects.profiles
              .where((profile) => profile.key != projects.activeProfile.key)
              .toList(growable: false);
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                const Text(
                  'Your projects',
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose a society project assigned to your admin account.',
                  style: TextStyle(color: AppColors.grey, height: 1.4),
                ),
                const SizedBox(height: 18),
                if (otherProjects.isEmpty)
                  const _ProjectInfoCard(
                    icon: Icons.apartment_outlined,
                    message: 'No other projects are assigned to this account.',
                  )
                else
                  for (final profile in projects.profiles)
                    _ProjectCard(
                      profile: profile,
                      isActive: profile.key == projects.activeProfile.key,
                      isSwitching: profile.key == _switchingProfileKey,
                      isDisabled: _switchingProfileKey != null,
                      onTap: () => _switchTo(profile, projects.activeProfile),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.profile,
    required this.isActive,
    required this.isSwitching,
    required this.isDisabled,
    required this.onTap,
  });

  final AuthProfile profile;
  final bool isActive;
  final bool isSwitching;
  final bool isDisabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        enabled: !isDisabled && !isActive,
        onTap: isActive ? null : onTap,
        leading: const CircleAvatar(
          backgroundColor: AppColors.primaryTint,
          child: Icon(Icons.apartment_rounded, color: AppColors.primary),
        ),
        title: Text(
          profile.label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(profile.sublabel),
        trailing: isSwitching
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : isActive
                ? const Chip(
                    label: Text('Current'),
                    visualDensity: VisualDensity.compact,
                  )
                : const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _ProjectInfoCard extends StatelessWidget {
  const _ProjectInfoCard({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, color: AppColors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.grey, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectLoadError extends StatelessWidget {
  const _ProjectLoadError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, height: 1.4),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
