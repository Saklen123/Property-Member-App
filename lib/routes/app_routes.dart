import 'package:flutter/material.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/main_shell.dart';
import 'package:jinanam_property_member/features/presentation/pages/login_page.dart';
import '../features/splash/presentation/pages/splash_page.dart';
import '../features/home_selection/presentation/pages/choose_home_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String chooseHome = '/choose-home';
  static const String dashboard = '/dashboard';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashPage(),
        login: (_) => const LoginPage(),
        chooseHome: (_) => const ChooseHomePage(),
        dashboard: (_) => const MainShell(),
      };
}
