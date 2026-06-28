// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'utils/config.dart';
import 'screens/splash_screen.dart';
import 'screens/auth_screens.dart';
import 'screens/dashboard_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/history_screen.dart';
import 'screens/patient_screens.dart';
import 'screens/result_screen.dart';
import 'screens/info_screen.dart';
import 'screens/admin_screens.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load .env
  await dotenv.load(fileName: '.env');

  // Init locale Indonesia untuk DateFormat di PDF
  await initializeDateFormatting('id_ID', null);

  // Init Supabase (menggantikan Firebase.initializeApp)
  await Supabase.initialize(
    url:       SupabaseConfig.url,
    anonKey:   SupabaseConfig.anonKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );

  runApp(const TBScanApp());
}

class TBScanApp extends StatelessWidget {
  const TBScanApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TBScan',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
    initialRoute: '/splash',
    routes: {
      '/splash':           (_) => const SplashScreen(),
      '/login':            (_) => const LoginScreen(),
      '/register':         (_) => const RegisterScreen(),
      '/forgot-password':  (_) => const ForgotPasswordScreen(),
      '/dashboard':    (_) => const DashboardScreen(),
      '/scan':         (_) => const ScanScreen(),
      '/history':      (_) => const HistoryScreen(),
      '/patients':     (_) => const PatientListScreen(),
      '/patients/add': (_) => const AddPatientScreen(),
      '/result':       (_) => const ResultScreen(),
      '/info':              (_) => const InfoScreen(),
      '/admin/master-data':    (_) => const MasterDataScreen(),
      '/admin/kelola-akun':    (_) => const KelolaAkunScreen(),
      '/admin/kelola-scandata':(_) => const KelolaScandataScreen(),
      '/admin/kelola-pasien':  (_) => const KelolaPasienScreen(),
      '/admin/stats':          (_) => const AdminStatsScreen(),
      '/admin/logs':           (_) => const AdminLogsScreen(),
    },
  );
}
