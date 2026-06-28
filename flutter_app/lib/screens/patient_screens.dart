import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';
import '../utils/config.dart';
import '../widgets/widgets.dart';

class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key});
  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  final _svc = SupabaseService();
  late Stream<List<PatientModel>> _stream;
  final String? _userId =
      Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _initStream();
  }

  void _initStream() {
    if (_userId != null) {
      _stream = _svc.getPatientsStream(_userId!);
    }
  }

  // Buat stream baru agar StreamBuilder reconnect dan ambil data terbaru
  void _refresh() {
    if (_userId == null) return;
    setState(() => _stream = _svc.getPatientsStream(_userId!));
  }

  Future<void> _goToAdd() async {
    await Navigator.pushNamed(context, '/patients/add');
    _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Data Pasien')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _goToAdd,
      icon: const Icon(Icons.person_add_rounded, color: Colors.white),
      label: const Text('Tambah', style: TextStyle(
        fontFamily: 'Poppins', color: Colors.white)),
      backgroundColor: AppTheme.primary,
    ),
    body: _userId == null
        ? const Center(child: Text('Tidak terautentikasi',
            style: TextStyle(fontFamily: 'Poppins')))
        : RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: StreamBuilder<List<PatientModel>>(
              stream: _stream,
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}',
                    style: const TextStyle(fontFamily: 'Poppins',
                      color: AppTheme.danger)));
                }
                final patients = snap.data ?? [];
                if (patients.isEmpty) {
                  return const Center(child: EmptyState(
                    icon: Icons.people_outline,
                    text: 'Belum ada data pasien.\nTambah pasien baru.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: patients.length,
                  itemBuilder: (_, i) {
                    final p   = patients[i];
                    final fmt = DateFormat('dd/MM/yyyy');
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor:
                              AppTheme.primary.withValues(alpha: 0.1),
                          child: Text(p.name[0].toUpperCase(),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              color: AppTheme.primary))),
                        title: Text(p.name, style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                        subtitle: Text(
                          '${p.birthPlace} · ${fmt.format(p.birthDate)} · '
                          '${p.gender == "L" ? "Laki-laki" : "Perempuan"}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppTheme.textGray)),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded, size: 16),
                        onTap: () => Navigator.pushNamed(
                          ctx, '/patients/detail', arguments: p),
                      ),
                    );
                  },
                );
              },
            ),
          ),
  );
}


class AddPatientScreen extends StatefulWidget {
  const AddPatientScreen({super.key});
  @override
  State<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends State<AddPatientScreen> {
  final _formKey        = GlobalKey<FormState>();
  final _nameCtrl       = TextEditingController();
  final _birthPlaceCtrl = TextEditingController();
  DateTime? _birthDate;
  String    _gender = 'L';
  bool      _saving = false;

  final _dateFmt = DateFormat('dd/MM/yyyy');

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
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) throw Exception('Tidak terautentikasi');

      final patient = PatientModel(
        id:         '',
        name:       _nameCtrl.text.trim(),
        birthPlace: _birthPlaceCtrl.text.trim(),
        birthDate:  _birthDate!,
        gender:     _gender,
        createdBy:  userId,
        createdAt:  DateTime.now(),
      );
      await SupabaseService().addPatient(patient);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pasien berhasil ditambahkan ✓'),
          backgroundColor: AppTheme.success));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e'),
          backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tambah Pasien')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(children: [

          // Nama Lengkap
          TextFormField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap *',
              prefixIcon: Icon(Icons.person_outline)),
            validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null),
          const SizedBox(height: 14),

          // Tempat Lahir
          TextFormField(
            controller: _birthPlaceCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Tempat Lahir *',
              prefixIcon: Icon(Icons.location_city_outlined)),
            validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null),
          const SizedBox(height: 14),

          // Tanggal Lahir
          GestureDetector(
            onTap: _pickDate,
            child: AbsorbPointer(
              child: TextFormField(
                decoration: InputDecoration(
                  labelText: 'Tanggal Lahir *',
                  prefixIcon: const Icon(Icons.cake_outlined),
                  hintText: 'Pilih tanggal',
                  suffixIcon: const Icon(Icons.calendar_today_rounded,
                    size: 18, color: AppTheme.primary),
                ),
                controller: TextEditingController(
                  text: _birthDate != null
                      ? _dateFmt.format(_birthDate!) : ''),
                validator: (_) =>
                  _birthDate == null ? 'Wajib diisi' : null,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Jenis Kelamin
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
            text: 'Simpan Pasien',
            icon: Icons.save_rounded,
            loading: _saving,
            onPressed: _save),
        ]),
      ),
    ),
  );
}
