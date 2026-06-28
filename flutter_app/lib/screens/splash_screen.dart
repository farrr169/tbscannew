// lib/screens/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/config.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _fade;
  late Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1200));
    _fade  = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
    _scale = Tween<double>(begin: 0.7, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _ctrl.forward();

    // Cek Supabase session yang tersimpan
    Future.delayed(const Duration(seconds: 2), _navigate);
  }

  void _navigate() {
    // Supabase menyimpan session di local storage secara otomatis
    final session = Supabase.instance.client.auth.currentSession;
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      session != null ? '/dashboard' : '/login',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.primary,
    body: Center(
      child: FadeTransition(
        opacity: _fade,
        child: ScaleTransition(
          scale: _scale,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset('assets/icon/app_icon.png',
                width: 100, height: 100, fit: BoxFit.cover),
            ),
            const SizedBox(height: 20),
            const Text('TBScan', style: TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w700,
              fontSize: 36, color: Colors.white, letterSpacing: 1.2)),
            const SizedBox(height: 6),
            const Text('TB Detection with Explainable AI', style: TextStyle(
              fontFamily: 'Poppins', fontSize: 13, color: Colors.white70)),
            const SizedBox(height: 40),
            const CircularProgressIndicator(color: Colors.white30, strokeWidth: 2),
          ]),
        ),
      ),
    ),
  );
}
