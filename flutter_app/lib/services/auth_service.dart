// lib/services/auth_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/models.dart';
import '../utils/config.dart';

class AuthService {
  final SupabaseClient _client = Supabase.instance.client;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Web Client ID dari Supabase Dashboard → Authentication → Providers → Google
    // (dipakai sebagai serverClientId agar Supabase bisa memverifikasi idToken-nya)
    serverClientId: SupabaseConfig.googleWebClientId,
  );

  // ── Current user ─────────────────────────────────────────────────────────
  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  bool get isLoggedIn => currentUser != null;

  // ── Get current user profile dari tabel profiles ──────────────────────
  Future<UserModel?> getCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final data = await _client
        .from(AppConstants.profilesTable)
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) return null;
    return UserModel.fromMap(data);
  }

  // ── Sign In ───────────────────────────────────────────────────────────
  Future<AuthResponse> signIn(String email, String password) async {
    return await _client.auth.signInWithPassword(
      email:    email,
      password: password,
    );
  }

  // ── Sign In with Google (native Google Sign-In + Supabase ID Token) ────
  Future<AuthResponse?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null; // user batal login

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;
    if (idToken == null) {
      throw Exception('Google Sign-In gagal: idToken tidak tersedia');
    }

    final response = await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );

    // Pastikan profile ada (trigger DB seharusnya sudah membuatnya,
    // ini hanya fallback jika trigger belum sempat jalan).
    final user = response.user;
    if (user != null) {
      final existing = await _client
          .from(AppConstants.profilesTable)
          .select('id')
          .eq('id', user.id)
          .maybeSingle();
      if (existing == null) {
        try {
          await _client.from(AppConstants.profilesTable).insert({
            'id': user.id,
            'name': user.userMetadata?['full_name'] ??
                user.userMetadata?['name'] ??
                user.email?.split('@').first ??
                'Pengguna',
            'email': user.email,
            'role': 'tenaga_medis',
            'photo_url': user.userMetadata?['avatar_url'],
          });
        } catch (_) {}
      }
    }

    return response;
  }

  // ── Sign Up ───────────────────────────────────────────────────────────
  // Profile dibuat otomatis via PostgreSQL trigger `on_auth_user_created`
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String?   faskes,
    DateTime? birthDate,
  }) async {
    final birthDateStr = birthDate != null
        ? '${birthDate.year.toString().padLeft(4,'0')}-'
          '${birthDate.month.toString().padLeft(2,'0')}-'
          '${birthDate.day.toString().padLeft(2,'0')}'
        : null;

    final response = await _client.auth.signUp(
      email:    email,
      password: password,
      data: {
        'name':       name,
        'role':       role,
        'faskes':     faskes,
        'birth_date': birthDateStr,
      },
    );

    // Update profile dengan data lengkap setelah signup
    if (response.user != null) {
      try {
        final updates = <String, dynamic>{'name': name};
        if (faskes       != null && faskes.isNotEmpty) updates['faskes']     = faskes;
        if (birthDateStr != null)                      updates['birth_date'] = birthDateStr;
        await _client
            .from(AppConstants.profilesTable)
            .update(updates)
            .eq('id', response.user!.id);
      } catch (_) {
        // Jika kolom birth_date belum ada di schema cache, abaikan error ini
        // Registrasi tetap berhasil; birth_date bisa diupdate via trigger
      }
    }

    return response;
  }

  // ── Sign Out ──────────────────────────────────────────────────────────
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _client.auth.signOut();
  }

  // ── Reset Password ────────────────────────────────────────────────────
  Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(
      email,
      redirectTo: 'tbscan://reset-password',
    );
  }

  // ── Update Profile ────────────────────────────────────────────────────
  Future<void> updateProfile({String? name, String? faskes, String? photoUrl}) async {
    final user = currentUser;
    if (user == null) return;

    final updates = <String, dynamic>{};
    if (name     != null) updates['name']      = name;
    if (faskes   != null) updates['faskes']    = faskes;
    if (photoUrl != null) updates['photo_url'] = photoUrl;

    if (updates.isNotEmpty) {
      await _client
          .from(AppConstants.profilesTable)
          .update(updates)
          .eq('id', user.id);
    }
  }
}
