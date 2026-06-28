// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';
import '../utils/config.dart';
import '../widgets/widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _auth     = AuthService();
  final _svc      = SupabaseService();

  UserModel? _user;
  Map<String, dynamic> _stats = {};
  bool _statsLoading = true;

  bool get _isAdmin {
    if (_user != null) return _user!.role == 'admin';
    final meta = _auth.currentUser?.userMetadata;
    return meta?['role'] == 'admin';
  }

  String get _displayName {
    if (_user != null) return _user!.name;
    final meta = _auth.currentUser?.userMetadata;
    if (meta != null && meta['name'] != null) return meta['name'] as String;
    return _auth.currentUser?.email?.split('@').first ?? '...';
  }

  String get _displayRole {
    if (_user != null) return _user!.role;
    final meta = _auth.currentUser?.userMetadata;
    if (meta != null && meta['role'] != null) return meta['role'] as String;
    return '';
  }

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'tenaga_medis': return 'Tenaga Medis';
      case 'dokter':       return 'Dokter';
      case 'admin':        return 'Administrator';
      default:             return role;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => _statsLoading = true);
    try {
      final uid = _auth.currentUser?.id;
      if (uid == null) return;

      // Tentukan admin dari metadata (instan, tanpa DB) agar stats bisa start paralel
      final metaIsAdmin =
          (_auth.currentUser?.userMetadata?['role'] as String?) == 'admin';

      // Jalankan profile + stats secara paralel
      final profileFuture = _auth.getCurrentProfile();
      final statsFuture   = metaIsAdmin
          ? _svc.getAdminStats()
          : _svc.getDashboardStats(uid);

      _user  = await profileFuture;
      _stats = await statsFuture;
    } catch (e) {
      debugPrint('Dashboard load error: $e');
    }
    if (mounted) setState(() => _statsLoading = false);
  }

  Future<void> _logout() async {
    await _auth.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bgLight,
    body: RefreshIndicator(
      onRefresh: _loadData,
      child: CustomScrollView(slivers: [
        // Gradient AppBar
        SliverAppBar(
          expandedHeight: 150,
          pinned: true,
          backgroundColor: AppTheme.primary,
          automaticallyImplyLeading: false,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryDark],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Selamat Datang,',
                    style: const TextStyle(fontFamily: 'Poppins',
                      fontSize: 13, color: Colors.white70)),
                  Text(
                    _displayName,
                    style: const TextStyle(fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700, fontSize: 20, color: Colors.white)),
                  if (_displayRole.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        _roleLabel(_displayRole),
                        style: const TextStyle(fontFamily: 'Poppins',
                          fontSize: 11, color: Colors.white, fontWeight: FontWeight.w500)),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              onPressed: _logout,
              tooltip: 'Keluar',
            ),
          ],
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                    // Stats
                    const Text('Statistik Pemeriksaan', style: TextStyle(
                      fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                      fontSize: 16, color: AppTheme.textDark)),
                    const SizedBox(height: 12),

                    if (_statsLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: CircularProgressIndicator()))
                    else if (_isAdmin) ...[
                      GridView.count(
                        crossAxisCount: 2, shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12, mainAxisSpacing: 12,
                        childAspectRatio: 1.2,
                        children: [
                          InfoCard(title: 'Total Scan',
                            value: '${_stats['total_scan'] ?? 0}',
                            icon: Icons.image_search_rounded, color: AppTheme.primary,
                            onTap: () => Navigator.pushNamed(
                                context, '/admin/kelola-scandata')),
                          InfoCard(title: 'Scan Berhasil',
                            value: '${_stats['total_berhasil'] ?? 0}',
                            icon: Icons.check_circle_rounded, color: AppTheme.success,
                            onTap: () => Navigator.pushNamed(
                                context, '/admin/kelola-scandata')),
                          InfoCard(title: 'Scan Gagal',
                            value: '${_stats['total_gagal'] ?? 0}',
                            icon: Icons.cancel_rounded, color: AppTheme.danger,
                            onTap: () => Navigator.pushNamed(context, '/admin/logs')),
                          InfoCard(title: 'Pengguna Aktif',
                            value: '${_stats['total_pengguna_aktif'] ?? 0}',
                            icon: Icons.group_rounded, color: AppTheme.accent,
                            onTap: () => Navigator.pushNamed(
                                context, '/admin/kelola-akun')),
                        ],
                      ),
                    ] else ...[
                      GridView.count(
                        crossAxisCount: 2, shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12, mainAxisSpacing: 12,
                        childAspectRatio: 1.2,
                        children: [
                          InfoCard(title: 'Total Scan',
                            value: '${_stats['total'] ?? 0}',
                            icon: Icons.image_search_rounded, color: AppTheme.primary,
                            onTap: () => Navigator.pushNamed(
                                context, '/history', arguments: 0)),
                          InfoCard(title: 'TB Positif',
                            value: '${_stats['tb_positive'] ?? 0}',
                            icon: Icons.warning_rounded, color: AppTheme.danger,
                            onTap: () => Navigator.pushNamed(
                                context, '/history', arguments: 1)),
                          InfoCard(title: 'Normal',
                            value: '${_stats['normal'] ?? 0}',
                            icon: Icons.check_circle_rounded, color: AppTheme.success,
                            onTap: () => Navigator.pushNamed(
                                context, '/history', arguments: 2)),
                          InfoCard(
                            title: 'Persentase TB',
                            value: '${(_stats['rate'] ?? 0.0).toStringAsFixed(1)}%',
                            icon: Icons.pie_chart_rounded, color: AppTheme.warning,
                            onTap: () => Navigator.pushNamed(
                                context, '/history', arguments: 1)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Menu
                    const Text('Menu Utama', style: TextStyle(
                      fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                      fontSize: 16, color: AppTheme.textDark)),
                    const SizedBox(height: 12),

                    if (_isAdmin) ...[
                      GridView.count(
                        crossAxisCount: 2, shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12, mainAxisSpacing: 12,
                        childAspectRatio: 1.1,
                        children: [
                          _MenuCard(
                            icon: Icons.manage_accounts_rounded,
                            label: 'Kelola Master Data',
                            color: AppTheme.primary,
                            onTap: () => Navigator.pushNamed(
                                context, '/admin/master-data').then((_) => _loadData())),
                          _MenuCard(
                            icon: Icons.bar_chart_rounded,
                            label: 'Dashboard Statistik',
                            color: AppTheme.warning,
                            onTap: () => Navigator.pushNamed(context, '/admin/stats')),
                          _MenuCard(
                            icon: Icons.receipt_long_rounded,
                            label: 'Log Aktivitas',
                            color: AppTheme.accent,
                            onTap: () => Navigator.pushNamed(context, '/admin/logs')),
                        ],
                      ),
                    ] else ...[
                      GridView.count(
                        crossAxisCount: 2, shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12, mainAxisSpacing: 12,
                        childAspectRatio: 1.1,
                        children: [
                          _MenuCard(
                            icon: Icons.document_scanner_rounded,
                            label: 'Scan Baru',
                            color: AppTheme.primary,
                            onTap: () => Navigator.pushNamed(
                                context, '/scan').then((_) => _loadData())),
                          _MenuCard(
                            icon: Icons.people_rounded,
                            label: 'Data Pasien',
                            color: AppTheme.accent,
                            onTap: () => Navigator.pushNamed(
                                context, '/patients').then((_) => _loadData())),
                          _MenuCard(
                            icon: Icons.history_rounded,
                            label: 'Riwayat',
                            color: AppTheme.warning,
                            onTap: () => Navigator.pushNamed(context, '/history')),
                          _MenuCard(
                            icon: Icons.info_rounded,
                            label: 'Info TB',
                            color: Colors.purple,
                            onTap: () => Navigator.pushNamed(context, '/info')),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Recent (hanya untuk tenaga medis)
                    if (!_isAdmin) ...[
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('Pemeriksaan Terbaru', style: TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                          fontSize: 16, color: AppTheme.textDark)),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(context, '/history'),
                          child: const Text('Lihat Semua', style: TextStyle(
                            fontFamily: 'Poppins', color: AppTheme.primary))),
                      ]),

                      // Stream dari Supabase Realtime
                      StreamBuilder<List<ExaminationModel>>(
                        stream: _svc.getExaminationsStream(
                            userId: _user?.id ?? _auth.currentUser?.id),
                        builder: (ctx, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snap.hasError) {
                            return Text('Error: ${snap.error}', style: const TextStyle(
                              fontFamily: 'Poppins', color: AppTheme.danger));
                          }
                          final exams = (snap.data ?? []).take(5).toList();
                          if (exams.isEmpty) {
                            return const EmptyState(
                              icon: Icons.document_scanner_outlined,
                              text: 'Belum ada pemeriksaan.\nMulai scan sekarang!');
                          }
                          return Column(children: exams.map((e) => ExamTile(
                            exam: e,
                            onTap: () => Navigator.pushNamed(
                                context, '/result', arguments: e),
                          )).toList());
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
                  ]),
          ),
        ),
      ]),
    ),
  );
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  final VoidCallback onTap;
  const _MenuCard({
    required this.icon, required this.label,
    required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(16),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
          color: color.withValues(alpha: 0.15), blurRadius: 10,
          offset: const Offset(0, 4))],
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 28)),
        const SizedBox(height: 10),
        Text(label, style: TextStyle(
          fontFamily: 'Poppins', fontWeight: FontWeight.w600,
          fontSize: 13, color: AppTheme.textDark)),
      ]),
    ),
  );
}
