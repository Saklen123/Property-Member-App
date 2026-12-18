import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jinanam_property_member/core/constants/app_colors.dart';
import 'package:jinanam_property_member/features/auth/bloc/login_cubit.dart';
import 'package:jinanam_property_member/features/auth/bloc/login_state.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_repository.dart';
import 'package:jinanam_property_member/routes/app_routes.dart';
import 'dart:async';
import 'package:jinanam_property_member/features/notifications/data/firebase_push_service.dart';

class SelectProfilePage extends StatelessWidget {
  const SelectProfilePage({super.key, required this.challenge});

  final LoginChallenge challenge;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginCubit(AuthRepository()),
      child: _SelectProfileView(challenge: challenge),
    );
  }
}

class _SelectProfileView extends StatelessWidget {
  const _SelectProfileView({required this.challenge});

  final LoginChallenge challenge;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<LoginCubit, LoginState>(
          listener: (context, state) {
            if (state is LoginSuccess) {
              final profile = state.session.profile;
              final route = profile.role == 'SOCIETY_ADMIN'
                  ? AppRoutes.societyAdmin
                  : switch (profile.family) {
                      AuthRoleFamily.resident => AppRoutes.dashboard,
                      AuthRoleFamily.admin => AppRoutes.adminPending,
                      AuthRoleFamily.security => AppRoutes.guard,
                      AuthRoleFamily.enquiry => AppRoutes.enquiryDashboard,
                      _ => AppRoutes.login,
                    };
              Navigator.pushNamedAndRemoveUntil(
                context,
                route,
                (_) => false,
              );
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => unawaited(
                  FirebasePushService.instance.onSessionChanged(state.session),
                ),
              );
            }
          },
          builder: (context, state) {
            final isLoading = state is LoginLoading;
            final error = state is LoginFailure ? state.message : null;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Choose a profile',
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Select the account access you want to use.',
                        style: TextStyle(
                          color: AppColors.grey,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          error,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: challenge.profiles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final profile = challenge.profiles[index];
                      return _ProfileCard(
                        profile: profile,
                        enabled: !isLoading,
                        onTap: () => context.read<LoginCubit>().selectProfile(
                              challenge: challenge,
                              profile: profile,
                            ),
                      );
                    },
                  ),
                ),
                if (isLoading)
                  const LinearProgressIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.primaryTint,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.enabled,
    required this.onTap,
  });

  final AuthProfile profile;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (profile.family) {
      AuthRoleFamily.resident => Icons.home_outlined,
      AuthRoleFamily.enquiry => Icons.explore_outlined,
      AuthRoleFamily.security => Icons.shield_outlined,
      _ => Icons.admin_panel_settings_outlined,
    };

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.label,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${profile.roleLabel} · ${profile.sublabel}',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.grey,
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
