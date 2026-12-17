import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'config.dart';
import 'screens/shell.dart';
import 'services/notification_service.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const BasheerApp());
}

class AppColors {
  static const primary = Color(0xFF0B8F7A);
  static const deep = Color(0xFF065F52);
  static const gold = Color(0xFFF2A93B);
  static const open = Color(0xFF15803D);
  static const closed = Color(0xFFB91C1C);
}

class BasheerApp extends StatelessWidget {
  const BasheerApp({super.key});

  ThemeData _theme(Brightness b) {
    final dark = b == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: b,
        primary: dark ? const Color(0xFF5EE3B2) : AppColors.deep,
        secondary: AppColors.gold,
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme),
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0E1715) : const Color(0xFFF4F7F6),
      cardTheme: CardTheme(
        elevation: 0,
        color: dark ? const Color(0xFF17231F) : Colors.white,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: const Shell(),
    );
  }
}
