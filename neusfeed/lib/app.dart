import 'package:flutter/material.dart';

import 'screens/app_session_controller.dart';

// ============================================================================
// APP ROOT & THEME (Member 1: UI/UX and Frontend Developer)
// ============================================================================
class NEUsFeedApp extends StatelessWidget {
  const NEUsFeedApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navyPrimary = Color(0xFF081E3F);
    const goldAccent = Color(0xFFB5892E);
    const surfaceBg = Color(0xFFF5F6F8);

    return MaterialApp(
      title: 'NEUsFeed CICS Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: navyPrimary,
          primary: navyPrimary,
          secondary: goldAccent,
          surface: surfaceBg,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: navyPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade200),
          ),
        ),
      ),
      home: const AppSessionController(),
    );
  }
}