// lib/screens/auth_screens.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../utils/config.dart';
import '../widgets/widgets.dart';

// ── LOGIN ──────────────────────────────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _auth      = AuthService();
  bool _loading    = false;
  bool _obscure    = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final res = await _auth.signIn(
        _emailCtrl.text.trim(),
        _passCtrl.text,
      );
      if (res.user != null && mounted) {
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } on AuthException catch (e) {
      if (mounted) _showError(_mapAuthError(e.message));
    } catch (e) {
      if (mounted) _showError('Terjadi kesalahan: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _loading = true);
    try {
      final res = await _auth.signInWithGoogle();
      if (res?.user != null && mounted) {
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } on AuthException catch (e) {
      if (mounted) _showError(_mapAuthError(e.message));
    } catch (e) {
      if (mounted) _showError('Login Google gagal: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), backgroundColor: AppTheme.danger));

  String _mapAuthError(String msg) {
    if (msg.contains('Invalid login'))    return 'Email atau password salah';
    if (msg.contains('Email not confirmed')) return 'Silakan konfirmasi email Anda terlebih dahulu';
    if (msg.contains('User not found'))   return 'Akun tidak ditemukan';
    return msg;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bgLight,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 40),
            // Logo
            Center(child: Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset('assets/icon/app_icon.png',
                  width: 80, height: 80, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
              const Text('TBScan', style: TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                fontSize: 28, color: AppTheme.textDark)),
              const Text('TB Detection with Explainable AI', style: TextStyle(
                fontFamily: 'Poppins', fontSize: 12, color: AppTheme.textGray)),
            ])),
            const SizedBox(height: 40),

            const Text('Masuk ke Akun', style: TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w700,
              fontSize: 22, color: AppTheme.textDark)),
            const SizedBox(height: 4),
            const Text('Silakan login dengan akun Anda', style: TextStyle(
              fontFamily: 'Poppins', fontSize: 13, color: AppTheme.textGray)),
            const SizedBox(height: 28),

            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined)),
              validator: (v) =>
                (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _passCtrl,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) =>
                (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
            ),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pushNamed(context, '/forgot-password'),
                child: const Text('Lupa Password?', style: TextStyle(
                  fontFamily: 'Poppins', color: AppTheme.primary,
                  fontWeight: FontWeight.w500)),
              ),
            ),
            const SizedBox(height: 8),

            PrimaryButton(
              text: 'Masuk',
              icon: Icons.login_rounded,
              loading: _loading,
              onPressed: _login,
            ),
            const SizedBox(height: 16),

            Row(children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('atau', style: TextStyle(
                  fontFamily: 'Poppins', fontSize: 12, color: AppTheme.textGray)),
              ),
              const Expanded(child: Divider()),
            ]),
            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: _loading ? null : _loginWithGoogle,
              icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
              label: const Text('Masuk dengan Google', style: TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),

            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('Belum punya akun? ', style: TextStyle(
                fontFamily: 'Poppins', color: AppTheme.textGray)),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/register'),
                child: const Text('Daftar Sekarang', style: TextStyle(
                  fontFamily: 'Poppins', color: AppTheme.primary,
                  fontWeight: FontWeight.w600)),
              ),
            ]),
          ]),
        ),
      ),
    ),
  );
}


// ── REGISTER ───────────────────────────────────────────────────────────────
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey      = GlobalKey<FormState>();
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _passCtrl     = TextEditingController();
  final _confirmCtrl  = TextEditingController();
  final _faskesCtrl   = TextEditingController();
  final _auth         = AuthService();
  bool      _loading   = false;
  bool      _obscure   = true;
  String    _role      = 'tenaga_medis';
  DateTime? _birthDate;

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: _birthDate ?? DateTime(1990),
      firstDate:   DateTime(1900),
      lastDate:    DateTime.now(),
      helpText:    'Pilih Tanggal Lahir',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Tanggal lahir wajib diisi'),
        backgroundColor: AppTheme.danger));
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await _auth.signUp(
        email:     _emailCtrl.text.trim(),
        password:  _passCtrl.text,
        name:      _nameCtrl.text.trim(),
        role:      _role,
        faskes:    _faskesCtrl.text.trim(),
        birthDate: _birthDate,
      );

      if (res.user != null && mounted) {
        // Supabase mengirim konfirmasi email secara default
        // Jika email confirm dimatikan di dashboard, langsung redirect
        if (res.session != null) {
          Navigator.pushReplacementNamed(context, '/dashboard');
        } else {
          _showSuccess(
            'Pendaftaran berhasil! Cek email Anda untuk konfirmasi akun.');
          Navigator.pop(context);
        }
      }
    } on AuthException catch (e) {
      if (mounted) _showError(e.message);
    } catch (e) {
      if (mounted) _showError('Terjadi kesalahan: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), backgroundColor: AppTheme.danger));

  void _showSuccess(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), backgroundColor: AppTheme.success,
      duration: const Duration(seconds: 5)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar Akun Baru')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(children: [
          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap *',
              prefixIcon: Icon(Icons.person_outline)),
            validator: (v) => v!.isEmpty ? 'Nama wajib diisi' : null,
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email *',
              prefixIcon: Icon(Icons.email_outlined)),
            validator: (v) => !v!.contains('@') ? 'Email tidak valid' : null,
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _passCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Password *',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => v!.length < 6 ? 'Minimal 6 karakter' : null,
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _confirmCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Konfirmasi Password *',
              prefixIcon: Icon(Icons.lock_outline)),
            validator: (v) => v != _passCtrl.text ? 'Password tidak cocok' : null,
          ),
          const SizedBox(height: 14),

          DropdownButtonFormField<String>(
            value: _role,
            decoration: const InputDecoration(
              labelText: 'Role *',
              prefixIcon: Icon(Icons.badge_outlined)),
            items: const [
              DropdownMenuItem(value: 'tenaga_medis', child: Text('Tenaga Medis')),
              DropdownMenuItem(value: 'admin',        child: Text('Admin')),
            ],
            onChanged: (v) => setState(() => _role = v!),
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _faskesCtrl,
            decoration: const InputDecoration(
              labelText: 'Fasyankes (Opsional)',
              prefixIcon: Icon(Icons.local_hospital_outlined)),
          ),
          const SizedBox(height: 14),

          // Tanggal Lahir (untuk verifikasi lupa password)
          InkWell(
            onTap: _pickBirthDate,
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Tanggal Lahir *',
                prefixIcon: const Icon(Icons.cake_outlined),
                suffixIcon: const Icon(Icons.calendar_today_rounded,
                  size: 18, color: AppTheme.primary),
                errorText: null,
              ),
              child: Text(
                _birthDate != null
                    ? DateFormat('dd MMMM yyyy', 'id_ID').format(_birthDate!)
                    : 'Pilih tanggal lahir',
                style: TextStyle(
                  fontFamily: 'Poppins', fontSize: 14,
                  color: _birthDate != null
                      ? AppTheme.textDark : AppTheme.textGray),
              ),
            ),
          ),
          const SizedBox(height: 28),

          PrimaryButton(
            text: 'Daftar Sekarang',
            icon: Icons.person_add_rounded,
            loading: _loading,
            onPressed: _register,
          ),
          const SizedBox(height: 12),

          // Info konfirmasi email
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.primary.withOpacity(0.2))),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.primary),
              SizedBox(width: 8),
              Expanded(child: Text(
                'Tanggal lahir digunakan untuk verifikasi lupa password.',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 11,
                  color: AppTheme.primary))),
            ]),
          ),
        ]),
      ),
    ),
  );
}


// ── LUPA PASSWORD ──────────────────────────────────────────────────────────
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  // Step 0 = verifikasi, 1 = input password baru, 2 = sukses
  int _step = 0;

  final _verifyFormKey = GlobalKey<FormState>();
  final _resetFormKey  = GlobalKey<FormState>();
  final _emailCtrl     = TextEditingController();
  final _passCtrl      = TextEditingController();
  final _confirmCtrl   = TextEditingController();
  final _svc           = SupabaseService();

  DateTime? _birthDate;
  bool _loading = false;
  bool _obscure = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: _birthDate ?? DateTime(1990),
      firstDate:   DateTime(1900),
      lastDate:    DateTime.now(),
      helpText:    'Pilih Tanggal Lahir',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _verify() async {
    if (!_verifyFormKey.currentState!.validate()) return;
    if (_birthDate == null) {
      _showSnack('Tanggal lahir wajib diisi', AppTheme.warning);
      return;
    }
    setState(() => _loading = true);
    try {
      final match = await _svc.verifyUserForReset(
          _emailCtrl.text.trim(), _birthDate!);
      if (!mounted) return;
      if (!match) {
        _showSnack('Email atau tanggal lahir tidak sesuai', AppTheme.danger);
      } else {
        setState(() => _step = 1);
      }
    } catch (e) {
      _showSnack('Terjadi kesalahan: $e', AppTheme.danger);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final ok = await _svc.resetPasswordWithVerification(
        _emailCtrl.text.trim(),
        _birthDate!,
        _passCtrl.text,
      );
      if (!mounted) return;
      if (!ok) {
        _showSnack('Verifikasi gagal, coba ulangi dari awal', AppTheme.danger);
        setState(() => _step = 0);
      } else {
        setState(() => _step = 2);
      }
    } catch (e) {
      _showSnack('Terjadi kesalahan: $e', AppTheme.danger);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, Color color) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: color));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_step == 0 ? 'Lupa Password'
          : _step == 1 ? 'Buat Password Baru' : 'Password Direset'),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _step == 0 ? _buildVerify()
            : _step == 1 ? _buildReset()
            : _buildSuccess(),
      ),
    ),
  );

  // ── Step 0: Verifikasi ────────────────────────────────────────────────────
  Widget _buildVerify() => Form(
    key: _verifyFormKey,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 16),
      _infoBox('Masukkan email dan tanggal lahir yang terdaftar '
               'untuk melakukan reset password.'),
      const SizedBox(height: 24),

      const Text('Email', style: TextStyle(fontFamily: 'Poppins',
        fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
      const SizedBox(height: 6),
      TextFormField(
        controller: _emailCtrl,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(
          hintText: 'contoh@email.com',
          prefixIcon: Icon(Icons.email_outlined)),
        validator: (v) =>
          (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
      ),
      const SizedBox(height: 20),

      const Text('Tanggal Lahir', style: TextStyle(fontFamily: 'Poppins',
        fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
      const SizedBox(height: 6),
      InkWell(
        onTap: _pickDate,
        borderRadius: BorderRadius.circular(8),
        child: InputDecorator(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.cake_outlined),
            suffixIcon: Icon(Icons.calendar_today_rounded,
              size: 18, color: AppTheme.primary)),
          child: Text(
            _birthDate != null
                ? DateFormat('dd MMMM yyyy', 'id_ID').format(_birthDate!)
                : 'Pilih tanggal lahir',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
              color: _birthDate != null ? AppTheme.textDark : AppTheme.textGray),
          ),
        ),
      ),
      const SizedBox(height: 32),

      PrimaryButton(
        text: 'Verifikasi',
        icon: Icons.verified_user_rounded,
        loading: _loading,
        onPressed: _verify,
      ),
      const SizedBox(height: 12),
      Center(child: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Kembali ke Login', style: TextStyle(
          fontFamily: 'Poppins', color: AppTheme.textGray)),
      )),
    ]),
  );

  // ── Step 1: Input Password Baru ──────────────────────────────────────────
  Widget _buildReset() => Form(
    key: _resetFormKey,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 16),
      _infoBox('Identitas terverifikasi. Buat password baru untuk akun\n'
               '${_emailCtrl.text.trim()}'),
      const SizedBox(height: 24),

      const Text('Password Baru', style: TextStyle(fontFamily: 'Poppins',
        fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
      const SizedBox(height: 6),
      TextFormField(
        controller: _passCtrl,
        obscureText: _obscure,
        decoration: InputDecoration(
          hintText: 'Minimal 6 karakter',
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _obscure = !_obscure))),
        validator: (v) =>
          (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
      ),
      const SizedBox(height: 16),

      const Text('Konfirmasi Password', style: TextStyle(fontFamily: 'Poppins',
        fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
      const SizedBox(height: 6),
      TextFormField(
        controller: _confirmCtrl,
        obscureText: _obscureConfirm,
        decoration: InputDecoration(
          hintText: 'Ulangi password baru',
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm))),
        validator: (v) =>
          v != _passCtrl.text ? 'Password tidak cocok' : null,
      ),
      const SizedBox(height: 32),

      PrimaryButton(
        text: 'Simpan Password Baru',
        icon: Icons.save_rounded,
        loading: _loading,
        onPressed: _resetPassword,
      ),
    ]),
  );

  // ── Step 2: Sukses ────────────────────────────────────────────────────────
  Widget _buildSuccess() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const SizedBox(height: 40),
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          color: AppTheme.success.withValues(alpha: 0.1),
          shape: BoxShape.circle),
        child: const Icon(Icons.check_circle_rounded,
          color: AppTheme.success, size: 48)),
      const SizedBox(height: 20),
      const Text('Password Berhasil Direset!', style: TextStyle(
        fontFamily: 'Poppins', fontWeight: FontWeight.w700,
        fontSize: 20, color: AppTheme.textDark), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      const Text('Silakan login menggunakan password baru Anda.',
        textAlign: TextAlign.center,
        style: TextStyle(fontFamily: 'Poppins',
          fontSize: 13, color: AppTheme.textGray)),
      const SizedBox(height: 32),
      PrimaryButton(
        text: 'Login Sekarang',
        icon: Icons.login_rounded,
        onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
      ),
    ],
  );

  Widget _infoBox(String text) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.primary.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.info_outline_rounded, color: AppTheme.primary, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(fontFamily: 'Poppins',
        fontSize: 12, color: AppTheme.primary))),
    ]),
  );
}
