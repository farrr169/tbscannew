// lib/screens/admin_screens.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';
import '../utils/config.dart';
import '../widgets/widgets.dart';

// ══════════════════════════════════════════════════════════════
// MasterDataScreen — landing page dengan 3 sub-menu
// ══════════════════════════════════════════════════════════════
class MasterDataScreen extends StatelessWidget {
  const MasterDataScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola Master Data')),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        const SizedBox(height: 8),
        _MenuTile(
          icon:     Icons.manage_accounts_rounded,
          color:    AppTheme.primary,
          title:    'Kelola Akun',
          subtitle: 'Lihat & edit informasi semua pengguna',
          onTap:    () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const KelolaAkunScreen())),
        ),
        const SizedBox(height: 12),
        _MenuTile(
          icon:     Icons.document_scanner_rounded,
          color:    AppTheme.danger,
          title:    'Kelola Scan Data',
          subtitle: 'Hapus riwayat pemeriksaan semua tenaga medis',
          onTap:    () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const KelolaScandataScreen())),
        ),
        const SizedBox(height: 12),
        _MenuTile(
          icon:     Icons.people_rounded,
          color:    AppTheme.accent,
          title:    'Kelola Pasien',
          subtitle: 'Edit data pasien semua tenaga medis',
          onTap:    () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const KelolaPasienScreen())),
        ),
      ]),
    ),
  );
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   title;
  final String   subtitle;
  final VoidCallback onTap;
  const _MenuTile({
    required this.icon, required this.color,
    required this.title, required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(
          color: color.withValues(alpha: 0.12),
          blurRadius: 10, offset: const Offset(0, 4))]),
      child: Row(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 28)),
        const SizedBox(width: 16),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w700,
              fontSize: 15, color: AppTheme.textDark)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(
              fontFamily: 'Poppins', fontSize: 12,
              color: AppTheme.textGray)),
          ],
        )),
        Icon(Icons.arrow_forward_ios_rounded, size: 16, color: color),
      ]),
    ),
  );
}


// ══════════════════════════════════════════════════════════════
// KelolaAkunScreen
// ══════════════════════════════════════════════════════════════
class KelolaAkunScreen extends StatefulWidget {
  const KelolaAkunScreen({super.key});
  @override
  State<KelolaAkunScreen> createState() => _KelolaAkunScreenState();
}

class _KelolaAkunScreenState extends State<KelolaAkunScreen> {
  final _svc  = SupabaseService();
  final _auth = AuthService();

  List<UserModel> _users = [];
  bool _loading = true;

  String get _currentUserId =>
      _auth.currentUser?.id ?? '';

  @override
  void initState() { super.initState(); _loadUsers(); }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try { _users = await _svc.getAllProfiles(); } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _confirmDelete(UserModel user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Akun', style: TextStyle(
          fontFamily: 'Poppins', fontWeight: FontWeight.w700,
          color: AppTheme.danger)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: const TextStyle(fontFamily: 'Poppins',
                  fontSize: 13, color: AppTheme.textDark),
                children: [
                  const TextSpan(text: 'Hapus akun '),
                  TextSpan(text: user.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: ' (${user.email})?'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Semua data scan dan pasien milik akun ini '
              'juga akan terhapus. Aksi ini tidak dapat dibatalkan.',
              style: TextStyle(fontFamily: 'Poppins',
                fontSize: 12, color: AppTheme.textGray)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(
              fontFamily: 'Poppins', color: AppTheme.textGray))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(
              fontFamily: 'Poppins', color: Colors.white))),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    try {
      await _svc.deleteUserByAdmin(user.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Akun berhasil dihapus'),
          backgroundColor: AppTheme.success));
        await _loadUsers();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal menghapus: $e'),
        backgroundColor: AppTheme.danger));
    }
  }

  Future<void> _showEditDialog(UserModel user) async {
    final nameCtrl = TextEditingController(text: user.name);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Pengguna', style: TextStyle(
          fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Nama',
              prefixIcon: Icon(Icons.person_outline_rounded)),
            style: const TextStyle(fontFamily: 'Poppins')),
          const SizedBox(height: 8),
          Text(user.email, style: const TextStyle(
            fontFamily: 'Poppins', fontSize: 12, color: AppTheme.textGray)),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(
              fontFamily: 'Poppins', color: AppTheme.textGray))),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _auth.resetPassword(user.email);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Email reset password dikirim'),
                    backgroundColor: AppTheme.success));
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal: $e'),
                    backgroundColor: AppTheme.danger));
              }
            },
            child: const Text('Reset Password', style: TextStyle(
              fontFamily: 'Poppins', color: AppTheme.warning))),
          ElevatedButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              Navigator.pop(ctx);
              if (newName.isEmpty) return;
              try {
                await _svc.updateProfileByAdmin(user.id, newName);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Profil berhasil diperbarui'),
                    backgroundColor: AppTheme.success));
                  await _loadUsers();
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal: $e'),
                    backgroundColor: AppTheme.danger));
              }
            },
            child: const Text('Simpan',
              style: TextStyle(fontFamily: 'Poppins'))),
        ],
      ),
    );
    nameCtrl.dispose();
  }

  String _roleLabel(String role) =>
      role == 'admin' ? 'Administrator' : 'Tenaga Medis';
  Color  _roleColor(String role) =>
      role == 'admin' ? AppTheme.danger : AppTheme.accent;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola Akun')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _loadUsers,
            child: _users.isEmpty
                ? const Center(child: Text('Belum ada pengguna',
                    style: TextStyle(fontFamily: 'Poppins',
                      color: AppTheme.textGray)))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _users.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final u = _users[i];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor:
                                _roleColor(u.role).withValues(alpha: 0.15),
                            child: Text(
                              u.name.isNotEmpty ? u.name[0].toUpperCase() : '?',
                              style: TextStyle(fontFamily: 'Poppins',
                                fontWeight: FontWeight.w700,
                                color: _roleColor(u.role)))),
                          title: Text(u.name, style: const TextStyle(
                            fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                            fontSize: 14)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.email, style: const TextStyle(
                                fontFamily: 'Poppins', fontSize: 12,
                                color: AppTheme.textGray)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _roleColor(u.role)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8)),
                                child: Text(_roleLabel(u.role),
                                  style: TextStyle(fontFamily: 'Poppins',
                                    fontSize: 11, fontWeight: FontWeight.w500,
                                    color: _roleColor(u.role)))),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_rounded,
                                  color: AppTheme.primary),
                                tooltip: 'Edit',
                                onPressed: () => _showEditDialog(u)),
                              IconButton(
                                icon: Icon(Icons.delete_rounded,
                                  color: u.id == _currentUserId
                                      ? AppTheme.divider
                                      : AppTheme.danger),
                                tooltip: u.id == _currentUserId
                                    ? 'Tidak dapat menghapus akun sendiri'
                                    : 'Hapus Akun',
                                onPressed: u.id == _currentUserId
                                    ? null
                                    : () => _confirmDelete(u)),
                            ],
                          ),
                        ),
                      );
                    }),
          ),
  );
}


// ══════════════════════════════════════════════════════════════
// KelolaScandataScreen
// ══════════════════════════════════════════════════════════════
class KelolaScandataScreen extends StatefulWidget {
  const KelolaScandataScreen({super.key});
  @override
  State<KelolaScandataScreen> createState() => _KelolaScandataScreenState();
}

class _KelolaScandataScreenState extends State<KelolaScandataScreen> {
  final _svc = SupabaseService();
  List<Map<String, dynamic>> _exams = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { _exams = await _svc.getAllExaminationsAdmin(); } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _confirmDelete(Map<String, dynamic> exam) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Pemeriksaan', style: TextStyle(
          fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        content: Text(
          'Hapus pemeriksaan pasien "${exam['patient_name']}"?\n'
          'Data tidak dapat dipulihkan.',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(
              fontFamily: 'Poppins', color: AppTheme.textGray))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(
              fontFamily: 'Poppins', color: Colors.white))),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await _svc.deleteExamination(
        exam['id'] as String,
        xrayUrl:    exam['xray_url']    as String?,
        heatmapUrl: exam['heatmap_url'] as String?,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pemeriksaan berhasil dihapus'),
          backgroundColor: AppTheme.success));
        await _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal hapus: $e'),
        backgroundColor: AppTheme.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Scan Data')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _exams.isEmpty
                  ? const Center(child: EmptyState(
                      icon: Icons.document_scanner_outlined,
                      text: 'Belum ada data pemeriksaan'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _exams.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final e         = _exams[i];
                        final label     = e['label'] as String;
                        final conf      = (e['confidence'] as num).toDouble();
                        // confidence >= 75% → TB POSITIF, < 75% → NORMAL
                        final isPos = conf >= AppConstants.confidenceThreshold;
                        final color     = isPos ? AppTheme.danger : AppTheme.success;
                        final createdAt = DateTime.parse(e['created_at'] as String);
                        final creator   = (e['profiles'] as Map<String, dynamic>?)?['name']
                            as String? ?? '-';

                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                            leading: Container(
                              width: 46, height: 46,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10)),
                              child: Icon(
                                isPos ? Icons.warning_rounded
                                      : Icons.check_circle_outline_rounded,
                                color: color, size: 26)),
                            title: Text(e['patient_name'] as String,
                              style: const TextStyle(fontFamily: 'Poppins',
                                fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Row(children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6)),
                                    child: Text(
                                      isPos ? 'TB POSITIF' : 'NORMAL',
                                      style: TextStyle(fontFamily: 'Poppins',
                                        fontSize: 11, fontWeight: FontWeight.w600,
                                        color: color))),
                                  const SizedBox(width: 6),
                                  Text('${conf.toStringAsFixed(1)}%',
                                    style: TextStyle(fontFamily: 'Poppins',
                                      fontSize: 12, fontWeight: FontWeight.w500,
                                      color: color)),
                                ]),
                                const SizedBox(height: 2),
                                Text('Oleh: $creator', style: const TextStyle(
                                  fontFamily: 'Poppins', fontSize: 11,
                                  color: AppTheme.textGray)),
                                Text(fmt.format(createdAt.toLocal()),
                                  style: const TextStyle(fontFamily: 'Poppins',
                                    fontSize: 11, color: AppTheme.textGray)),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                color: AppTheme.danger),
                              tooltip: 'Hapus',
                              onPressed: () => _confirmDelete(e)),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}


// ══════════════════════════════════════════════════════════════
// KelolaPasienScreen
// ══════════════════════════════════════════════════════════════
class KelolaPasienScreen extends StatefulWidget {
  const KelolaPasienScreen({super.key});
  @override
  State<KelolaPasienScreen> createState() => _KelolaPasienScreenState();
}

class _KelolaPasienScreenState extends State<KelolaPasienScreen> {
  final _svc = SupabaseService();
  List<Map<String, dynamic>> _patients = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { _patients = await _svc.getAllPatientsAdmin(); } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _confirmDelete(Map<String, dynamic> p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Pasien', style: TextStyle(
          fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        content: Text(
          'Hapus pasien "${p['name']}"?\n'
          'Seluruh riwayat pemeriksaan pasien ini juga akan terhapus.',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(
              fontFamily: 'Poppins', color: AppTheme.textGray))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(
              fontFamily: 'Poppins', color: Colors.white))),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await _svc.adminDeletePatient(p['id'] as String);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pasien berhasil dihapus'),
          backgroundColor: AppTheme.success));
        await _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal hapus: $e'),
        backgroundColor: AppTheme.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Pasien')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _patients.isEmpty
                  ? const Center(child: EmptyState(
                      icon: Icons.people_outline,
                      text: 'Belum ada data pasien'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _patients.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final p       = _patients[i];
                        final bDate   = DateTime.parse(p['birth_date'] as String);
                        final creator = (p['profiles'] as Map<String, dynamic>?)?['name']
                            as String? ?? '-';

                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              radius: 24,
                              backgroundColor:
                                  AppTheme.accent.withValues(alpha: 0.1),
                              child: Text(
                                (p['name'] as String)[0].toUpperCase(),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.accent))),
                            title: Text(p['name'] as String, style: const TextStyle(
                              fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                              fontSize: 14)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${p['birth_place']} · ${fmt.format(bDate)} · '
                                  '${p['gender'] == 'L' ? 'Laki-laki' : 'Perempuan'}',
                                  style: const TextStyle(fontFamily: 'Poppins',
                                    fontSize: 12, color: AppTheme.textGray)),
                                Text('Oleh: $creator', style: const TextStyle(
                                  fontFamily: 'Poppins', fontSize: 11,
                                  color: AppTheme.textGray)),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded,
                                    color: AppTheme.primary),
                                  tooltip: 'Edit',
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) =>
                                        AdminEditPatientScreen(data: p)),
                                  ).then((_) => _load())),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded,
                                    color: AppTheme.danger),
                                  tooltip: 'Hapus',
                                  onPressed: () => _confirmDelete(p)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}


// ══════════════════════════════════════════════════════════════
// AdminEditPatientScreen
// ══════════════════════════════════════════════════════════════
class AdminEditPatientScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const AdminEditPatientScreen({super.key, required this.data});
  @override
  State<AdminEditPatientScreen> createState() => _AdminEditPatientScreenState();
}

class _AdminEditPatientScreenState extends State<AdminEditPatientScreen> {
  final _formKey        = GlobalKey<FormState>();
  final _nameCtrl       = TextEditingController();
  final _birthPlaceCtrl = TextEditingController();
  DateTime? _birthDate;
  String    _gender = 'L';
  bool      _saving = false;

  final _dateFmt = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _nameCtrl.text       = widget.data['name']        as String? ?? '';
    _birthPlaceCtrl.text = widget.data['birth_place'] as String? ?? '';
    _gender = widget.data['gender'] as String? ?? 'L';
    final bd = widget.data['birth_date'];
    if (bd != null) _birthDate = DateTime.parse(bd as String);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _birthPlaceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: _birthDate ?? DateTime(2000),
      firstDate:   DateTime(1900),
      lastDate:    DateTime.now(),
      locale:      const Locale('id', 'ID'),
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Tanggal lahir wajib diisi'),
        backgroundColor: AppTheme.warning));
      return;
    }
    setState(() => _saving = true);
    try {
      final patient = PatientModel(
        id:         widget.data['id']        as String,
        name:       _nameCtrl.text.trim(),
        birthPlace: _birthPlaceCtrl.text.trim(),
        birthDate:  _birthDate!,
        gender:     _gender,
        createdBy:  widget.data['created_by'] as String,
        createdAt:  DateTime.parse(widget.data['created_at'] as String),
      );
      await SupabaseService().adminUpdatePatient(patient);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Data pasien berhasil diperbarui ✓'),
          backgroundColor: AppTheme.success));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal: $e'),
        backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit Data Pasien')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(children: [
          TextFormField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap *',
              prefixIcon: Icon(Icons.person_outline)),
            validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null),
          const SizedBox(height: 14),
          TextFormField(
            controller: _birthPlaceCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Tempat Lahir *',
              prefixIcon: Icon(Icons.location_city_outlined)),
            validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _pickDate,
            child: AbsorbPointer(
              child: TextFormField(
                decoration: InputDecoration(
                  labelText: 'Tanggal Lahir *',
                  prefixIcon: const Icon(Icons.cake_outlined),
                  suffixIcon: const Icon(Icons.calendar_today_rounded,
                    size: 18, color: AppTheme.primary)),
                controller: TextEditingController(
                  text: _birthDate != null ? _dateFmt.format(_birthDate!) : ''),
                validator: (_) =>
                  _birthDate == null ? 'Wajib diisi' : null))),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _gender,
            decoration: const InputDecoration(
              labelText: 'Jenis Kelamin *',
              prefixIcon: Icon(Icons.wc_rounded)),
            items: const [
              DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
              DropdownMenuItem(value: 'P', child: Text('Perempuan')),
            ],
            onChanged: (v) => setState(() => _gender = v!)),
          const SizedBox(height: 28),
          PrimaryButton(
            text:      'Simpan Perubahan',
            icon:      Icons.save_rounded,
            loading:   _saving,
            onPressed: _save),
        ]),
      ),
    ),
  );
}


// ══════════════════════════════════════════════════════════════
// AdminStatsScreen (tidak berubah)
// ══════════════════════════════════════════════════════════════
class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({super.key});
  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  final _svc = SupabaseService();
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() { super.initState(); _loadStats(); }

  Future<void> _loadStats() async {
    setState(() => _loading = true);
    try { _stats = await _svc.getAdminStats(); } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  double get _successRate {
    final total    = (_stats['total_scan']     ?? 0) as int;
    final berhasil = (_stats['total_berhasil'] ?? 0) as int;
    if (total == 0) return 0.0;
    return berhasil / total;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dashboard Statistik')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _loadStats,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Ringkasan Scan Global', style: TextStyle(
                    fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                    fontSize: 16, color: AppTheme.textDark)),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2, shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12, mainAxisSpacing: 12,
                    childAspectRatio: 1.2,
                    children: [
                      InfoCard(title: 'Total Scan',
                        value: '${_stats['total_scan'] ?? 0}',
                        icon: Icons.image_search_rounded, color: AppTheme.primary),
                      InfoCard(title: 'Scan Berhasil',
                        value: '${_stats['total_berhasil'] ?? 0}',
                        icon: Icons.check_circle_rounded, color: AppTheme.success),
                      InfoCard(title: 'Scan Gagal',
                        value: '${_stats['total_gagal'] ?? 0}',
                        icon: Icons.cancel_rounded, color: AppTheme.danger),
                      InfoCard(title: 'Pengguna Aktif',
                        value: '${_stats['total_pengguna_aktif'] ?? 0}',
                        icon: Icons.group_rounded, color: AppTheme.accent),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Tingkat Keberhasilan Scan',
                                style: TextStyle(fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600, fontSize: 14,
                                  color: AppTheme.textDark)),
                              Text('${(_successRate * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700, fontSize: 16,
                                  color: AppTheme.success)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: _successRate, minHeight: 12,
                              backgroundColor:
                                  AppTheme.danger.withValues(alpha: 0.2),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppTheme.success))),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _legendDot(AppTheme.success, 'Berhasil'),
                              _legendDot(AppTheme.danger,  'Gagal'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
  );

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 10, height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontFamily: 'Poppins',
        fontSize: 12, color: AppTheme.textGray)),
    ],
  );
}


// ══════════════════════════════════════════════════════════════
// AdminLogsScreen (tidak berubah)
// ══════════════════════════════════════════════════════════════
class AdminLogsScreen extends StatelessWidget {
  const AdminLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = SupabaseService();
    final fmt = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(title: const Text('Log Aktivitas Scan')),
      body: StreamBuilder<List<ScanLogModel>>(
        stream: svc.getScanLogsStream(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}',
              style: const TextStyle(fontFamily: 'Poppins',
                color: AppTheme.danger)));
          }
          final logs = snap.data ?? [];
          if (logs.isEmpty) {
            return const Center(child: EmptyState(
              icon: Icons.receipt_long_outlined,
              text: 'Belum ada log aktivitas'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: logs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final log   = logs[i];
              final color = log.isSuccess ? AppTheme.success : AppTheme.danger;
              final icon  = log.isSuccess
                  ? Icons.check_circle_rounded
                  : Icons.cancel_rounded;
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                  leading: Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 24)),
                  title: Row(children: [
                    Expanded(child: Text(log.userName,
                      style: const TextStyle(fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600, fontSize: 14),
                      overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8)),
                      child: Text(log.isSuccess ? 'Berhasil' : 'Gagal',
                        style: TextStyle(fontFamily: 'Poppins',
                          fontSize: 11, fontWeight: FontWeight.w600,
                          color: color))),
                  ]),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (log.patientName != null) ...[
                        const SizedBox(height: 2),
                        Text('Pasien: ${log.patientName}',
                          style: const TextStyle(fontFamily: 'Poppins',
                            fontSize: 12, color: AppTheme.textDark)),
                      ],
                      if (!log.isSuccess && log.errorMsg != null) ...[
                        const SizedBox(height: 2),
                        Text(log.errorMsg!, style: const TextStyle(
                          fontFamily: 'Poppins', fontSize: 11,
                          color: AppTheme.danger),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      ],
                      const SizedBox(height: 2),
                      Text(fmt.format(log.createdAt.toLocal()),
                        style: const TextStyle(fontFamily: 'Poppins',
                          fontSize: 11, color: AppTheme.textGray)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
