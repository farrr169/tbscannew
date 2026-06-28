// lib/utils/config.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SupabaseConfig {
  static String get url       => dotenv.env['SUPABASE_URL']      ?? '';
  static String get anonKey   => dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  static String get backendUrl=> dotenv.env['BACKEND_URL']       ?? 'http://10.0.2.2:5000';
  // Web Client ID dari Google Cloud Console, dipasang juga di
  // Supabase Dashboard → Authentication → Providers → Google
  static String get googleWebClientId => dotenv.env['GOOGLE_WEB_CLIENT_ID'] ?? '';
}


// lib/utils/constants.dart
class AppConstants {
  // Supabase Tables
  static const String profilesTable    = 'profiles';
  static const String patientsTable    = 'patients';
  static const String examinationsTable= 'examinations';

  static const String scanLogsTable    = 'scan_logs';

  // Supabase Storage Buckets
  static const String xrayBucket      = 'xray-images';
  static const String heatmapBucket   = 'heatmap-images';

  // Backend API
  static const String predictEndpoint = '/api/predict';
  static const String healthEndpoint  = '/api/health';
  static const String notifyEndpoint  = '/api/notify/tb-alert';

  // App Config
  // Threshold optimal F1 dari hasil training model terbaru (ml_training/models)
  static const double confidenceThreshold = 79.0;
  static const Duration apiTimeout = Duration(seconds: 30);
}


class AppTheme {
  static const Color primary     = Color(0xFF1565C0);
  static const Color primaryDark = Color(0xFF0D47A1);
  static const Color accent      = Color(0xFF00ACC1);
  static const Color success     = Color(0xFF2E7D32);
  static const Color warning     = Color(0xFFF57F17);
  static const Color danger      = Color(0xFFC62828);
  static const Color bgLight     = Color(0xFFF5F7FA);
  static const Color cardWhite   = Color(0xFFFFFFFF);
  static const Color textDark    = Color(0xFF1A237E);
  static const Color textGray    = Color(0xFF757575);
  static const Color divider     = Color(0xFFE0E0E0);

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    fontFamily: 'Poppins',
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: bgLight,
    appBarTheme: const AppBarTheme(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        fontSize: 18,
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardWhite,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        textStyle: const TextStyle(
          fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 2)),
      labelStyle: const TextStyle(color: textGray, fontFamily: 'Poppins'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
  );
}
