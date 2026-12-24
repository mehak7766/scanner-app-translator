import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_state.dart';
import 'cloud_service.dart';
import 'screens/history.dart';
import 'screens/home.dart';
import 'screens/intro.dart';
import 'screens/login.dart';
import 'screens/scan.dart';
import 'screens/settings.dart';
import 'screens/voice.dart';
import 'supabase_config.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cloudReady = false; // stays false => app works offline-only
  if (supabaseConfigured) {
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
      cloudReady = true;
    } catch (_) {}
  }
  await appState.load();
  if (cloudReady) appState.syncWithCloud(); // not awaited on purpose
  runApp(const MyApp());
}

ThemeData _theme(bool dark) {
  final scheme = ColorScheme.fromSeed(
    seedColor: kViolet,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    primary: dark ? const Color(0xFFA79BFF) : kViolet,
    onPrimary: dark ? kMidnight : Colors.white,
    secondary: kCyan,
    tertiary: kPink,
    surface: dark ? const Color(0xFF141A38) : Colors.white,
  );
  final bg = dark ? kMidnight : const Color(0xFFF4F1FF);
  final fieldFill = dark ? const Color(0xFF1B2247) : Colors.white;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF141A38) : const Color(0xFF4A3DD6),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: const TextStyle(
          color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.18)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldFill,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary.withValues(alpha: 0.25))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 2)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    drawerTheme: DrawerThemeData(
        backgroundColor: dark ? kMidnight : const Color(0xFFF9F7FF)),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (_, __) => MaterialApp(
        title: 'Text Scanner & Translator',
        debugShowCheckedModeBanner: false,
        theme: _theme(appState.darkMode),
        initialRoute: '/',
        routes: {
          '/': (_) => const SplashScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/home': (_) => const HomeScreen(),
          '/languages': (_) => const LanguageScreen(),
          '/camera': (_) => const CameraScreen(),
          '/voice': (_) => const VoiceScreen(),
          '/history': (_) => const HistoryScreen(),
          '/favorites': (_) => const HistoryScreen(initialTab: 1),
          '/settings': (_) => const SettingsScreen(),
          '/login': (_) => const LoginScreen(),
        },
      ),
    );
  }
}
