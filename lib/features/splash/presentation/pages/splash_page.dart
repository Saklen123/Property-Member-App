import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../features/auth/data/auth_models.dart';
import '../../../../features/auth/data/auth_session_store.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../notifications/data/firebase_push_service.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _scale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();

    _routeAfterSplash();
  }

  Future<void> _routeAfterSplash() async {
    await Future.delayed(const Duration(milliseconds: 2600));
    if (!mounted) return;

    try {
      final session = await SecureAuthSessionStore().read();
      if (!mounted) return;
      final profile = session?.profile;
      final route = profile?.role == 'SOCIETY_ADMIN'
          ? AppRoutes.societyAdmin
          : switch (profile?.family) {
              AuthRoleFamily.resident => AppRoutes.dashboard,
              AuthRoleFamily.admin => AppRoutes.adminPending,
              AuthRoleFamily.security => AppRoutes.guard,
              AuthRoleFamily.enquiry => AppRoutes.enquiryDashboard,
              _ => AppRoutes.login,
            };
      Navigator.pushReplacementNamed(context, route);
      if (session != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => unawaited(
            FirebasePushService.instance.onSessionChanged(session),
          ),
        );
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pushReplacementNamed(context, AppRoutes.login);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final logoSize =
                  (constraints.maxWidth - 48).clamp(200.0, 320.0).toDouble();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _fade,
                    child: ScaleTransition(
                      scale: _scale,
                      child: Container(
                        width: logoSize,
                        height: logoSize,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                            color: const Color(0xFFDCE4EF),
                          ),
                          borderRadius: BorderRadius.circular(38),
                        ),
                        child: Image.asset(
                          'assets/jinanam_property_logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stack) => const Icon(
                            Icons.apartment_rounded,
                            color: AppColors.primary,
                            size: 150,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SlideTransition(
                    position: _slide,
                    child: FadeTransition(
                      opacity: _fade,
                      child: Column(
                        children: [
                          Text(
                            'JiNANAM',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFF082D66),
                              fontSize: logoSize * 0.125,
                              fontWeight: FontWeight.w700,
                              letterSpacing: logoSize * 0.018,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PROPERTY',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFF082D66),
                              fontSize: logoSize * 0.055,
                              fontWeight: FontWeight.w400,
                              letterSpacing: logoSize * 0.035,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  FadeTransition(
                    opacity: _fade,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _BrandDot(color: Color(0xFFE31824)),
                        SizedBox(width: 16),
                        _BrandDot(color: Color(0xFFFFB516)),
                        SizedBox(width: 16),
                        _BrandDot(color: Color(0xFF0A8138)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BrandDot extends StatelessWidget {
  const _BrandDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
