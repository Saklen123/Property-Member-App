import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // 👈 Import Google Fonts
import 'core/constants/app_colors.dart';
import 'core/constants/app_strings.dart';
import 'features/notifications/data/firebase_push_service.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebasePushService.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: FirebasePushService.navigatorKey,
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,

      // ================= APPLY GLOBAL THEME =================
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),

        // 1. Apply Inter to standard text
        textTheme: GoogleFonts.interTextTheme(
          Theme.of(context).textTheme,
        ),

        // 2. Apply Inter to Primary Text Theme (buttons, etc)
        primaryTextTheme: GoogleFonts.interTextTheme(
          Theme.of(context).primaryTextTheme,
        ),

        // 3. Ensure AppBar uses Inter
        appBarTheme: AppBarTheme(
          titleTextStyle: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          toolbarTextStyle: GoogleFonts.inter(
            color: Colors.white,
          ),
        ),

        // 4. Ensure dialogs, input fields, etc. use Inter
        fontFamily: GoogleFonts.inter().fontFamily,
      ),

      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
    );
  }
}
