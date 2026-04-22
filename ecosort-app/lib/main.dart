import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'services/municipal_service.dart';
import 'services/notification_service.dart';
import 'services/pickup_prefs_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Load (or seed) the municipal policy before the UI renders so screens can
  // read pickup schedule / disposal rules synchronously.
  await MunicipalService.instance.init();
  // Initialize local notifications so pickup reminders can be scheduled
  // as soon as prefs are loaded. Best-effort: failures don't break the app.
  await NotificationService.instance.init();
  // Best-effort prefs load; no-ops if the user isn't signed in yet and
  // gets re-tried when the prefs screen opens.
  await PickupPrefsService.instance.load();
  runApp(const EcoSortApp());
}

class EcoSortApp extends StatelessWidget {
  const EcoSortApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EcoSort',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF0F7B6C),
          onPrimary: Colors.white,
          secondary: Color(0xFF2196A5),
          tertiary: Color(0xFF4A90E2),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF112A2A),
          onSurfaceVariant: Color(0xFF5B7171),
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F8F8),
        textTheme: GoogleFonts.plusJakartaSansTextTheme().copyWith(
          displaySmall: GoogleFonts.lexend(
            fontSize: 36,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: const Color(0xFF0B2E2B),
          ),
          headlineSmall: GoogleFonts.lexend(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: const Color(0xFF102F2D),
          ),
          titleMedium: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF173B38),
          ),
          bodyMedium: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            height: 1.35,
            color: const Color(0xFF4E6665),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Color(0xFF0F2E2C),
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          elevation: 6,
          shadowColor: const Color(0x14000000),
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          margin: EdgeInsets.zero,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
