import 'package:flutter/material.dart';
import '../../../../features/auth/data/auth_models.dart';
import '../../../../features/auth/data/auth_session_store.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';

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
      final route = switch (session?.profile.family) {
        AuthRoleFamily.resident => AppRoutes.dashboard,
        AuthRoleFamily.admin => AppRoutes.adminPending,
        AuthRoleFamily.enquiry => AppRoutes.enquiryDashboard,
        _ => AppRoutes.login,
      };
      Navigator.pushReplacementNamed(context, route);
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // ============ CENTERED LOGO + SLOGAN ============
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo
                  FadeTransition(
                    opacity: _fade,
                    child: ScaleTransition(
                      scale: _scale,
                      child: Image.asset(
                        'assets/logo.png',
                        height: 260,
                        width: 260,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stack) => const Icon(
                          Icons.apartment_rounded,
                          color: AppColors.primary,
                          size: 160,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Slogan block
                  SlideTransition(
                    position: _slide,
                    child: FadeTransition(
                      opacity: _fade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Column(
                          children: [
                            // Thin divider
                            Container(
                              height: 1,
                              width: 48,
                              color: AppColors.lightGrey,
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Your home, your space,\nyour peace of mind.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.5,
                                color: AppColors.grey,
                                height: 1.6,
                                letterSpacing: 0.3,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ============ BOTTOM LOADER + FOOTER ============
            Positioned(
              left: 0,
              right: 0,
              bottom: 32,
              child: FadeTransition(
                opacity: _fade,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '© 2026 JiNANAM',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.grey.withOpacity(0.9),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
