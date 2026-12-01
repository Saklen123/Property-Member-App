import 'package:flutter/material.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/main_shell.dart';
import 'package:jinanam_property_member/features/presentation/pages/login_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/admin_access_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/enquiry_signup_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/resident_signup_page.dart';
import 'package:jinanam_property_member/features/auth/presentation/pages/signup_choice_page.dart';
import 'package:jinanam_property_member/features/enquiry/presentation/pages/enquiry_dashboard_page.dart';
import '../features/splash/presentation/pages/splash_page.dart';
import '../features/home_selection/presentation/pages/choose_home_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String residentSignup = '/signup/resident';
  static const String enquirySignup = '/signup/enquiry';
  static const String enquiryDashboard = '/enquiry/dashboard';
  static const String chooseHome = '/choose-home';
  static const String dashboard = '/dashboard';
  static const String adminPending = '/admin';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashPage(),
        login: (_) => const LoginPage(),
        signup: (_) => const SignupChoicePage(),
        residentSignup: (_) => const ResidentSignupPage(),
        enquirySignup: (_) => const EnquirySignupPage(),
        enquiryDashboard: (_) => const EnquiryDashboardPage(),
        chooseHome: (_) => const ChooseHomePage(),
        dashboard: (_) => const MainShell(),
        adminPending: (_) => const AdminAccessPage(),
      };
}
