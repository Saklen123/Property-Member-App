import 'package:flutter/material.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/main_shell.dart';
import 'package:jinanam_property_member/features/presentation/pages/login_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/admin_access_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/enquiry_signup_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/resident_signup_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/signup_choice_page.dart';
import 'package:jinanam_property_member/features/enquiry/presentation/pages/enquiry_dashboard_page.dart';
import 'package:jinanam_property_member/features/community_rules/presentation/pages/resident_community_rules_page.dart';
import 'package:jinanam_property_member/features/society_admin/presentation/pages/society_admin_home_page.dart';
import 'package:jinanam_property_member/features/guard/presentation/pages/guard_home_page.dart';
import '../features/splash/presentation/pages/splash_page.dart';
import '../features/home_selection/presentation/pages/choose_home_page.dart';
import '../features/user_agreement/presentation/pages/resident_user_agreement_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String signup = '/signup';
  static const String residentSignup = '/signup/resident';
  static const String enquirySignup = '/signup/enquiry';
  static const String enquiryDashboard = '/enquiry/dashboard';
  static const String chooseHome = '/choose-home';
  static const String dashboard = '/dashboard';
  static const String residentRulesGate = '/resident/rules-gate';
  static const String residentHome = '/resident/home';
  static const String adminPending = '/admin';
  static const String societyAdmin = '/society-admin';
  static const String guard = '/guard';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashPage(),
        login: (_) => const LoginPage(),
        forgotPassword: (_) => const ForgotPasswordPage(),
        signup: (_) => const SignupChoicePage(),
        residentSignup: (_) => const ResidentSignupPage(),
        enquirySignup: (_) => const EnquirySignupPage(),
        enquiryDashboard: (_) => const EnquiryDashboardPage(),
        chooseHome: (_) => const ChooseHomePage(),
        dashboard: (_) => const ResidentUserAgreementPage(isLoginGate: true),
        residentRulesGate: (_) =>
            const ResidentCommunityRulesPage(isLoginGate: true),
        residentHome: (_) => const MainShell(),
        adminPending: (_) => const AdminAccessPage(),
        societyAdmin: (_) => const SocietyAdminHomePage(),
        guard: (_) => const GuardHomePage(),
      };
}
