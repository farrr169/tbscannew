// lib/screens/scan_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';
import '../utils/config.dart';
import '../widgets/widgets.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _auth    = AuthService();
  final _svc     = SupabaseService();
  final _storage = StorageService();
  final _picker  = ImagePicker();

  File?          _selectedImage;
  bool           _analyzing  = false;
  String         _statusText = '';
  PatientModel?  _selectedPatient;

  Future<void> _pickImage(ImageSource source) async {
    // maxWidth/maxHeight: sesuai batas backend (max 4096)
    // imageQuality: 100 = JPEG lossless, tidak ada compression artifacts
    final picked = await _picker.pickImage(
      source:       source,
      maxWidth:     4096,
      maxHeight:    4096,
      imageQuality: 100,
    );
    if (picked != null) setState(() => _selectedImage = File(picked.path));
  }

  Future<void> _analyze() async {
    if (_selectedImage == null) {
      _showSnack('Pilih gambar X-Ray terlebih dahulu', AppTheme.warning);
      return;
    }
    if (_selectedPatient == null) {
      _showPatientPicker();
      return;
    }

    setState(() { _analyzing = true; _statusText = 'Mengirim ke AI server...'; });

    // Ambil profil user di awal agar tersedia untuk logging
    final user = await _auth.getCurrentProfile();

    // 1. Panggil Flask backend
    final result = await ApiService.predict(_selectedImage!);
    if (!result.success) {
      setState(() => _analyzing = false);
      // Log kegagalan analisis
      if (user != null) {
        try {
          await _svc.addScanLog(ScanLogModel(
            id: '',
            userId: user.id,
            userName: user.name,
            patientId: _selectedPatient?.id,
            patientName: _selectedPatient?.name,
            status: 'gagal',
            errorMsg: result.error ?? 'Analisis gagal',
            createdAt: DateTime.now(),
          ));
        } catch (_) {}
      }
      if (mounted) _showSnack(result.error ?? 'Analisis gagal', AppTheme.danger);
      return;
    }

    setState(() => _statusText = 'Menyimpan gambar ke Supabase Storage...');
    try {
      if (user == null) throw Exception('User tidak ditemukan');

      // 2. Upload ke Supabase Storage
      final xrayUrl    = await _storage.uploadXray(_selectedImage!, user.id);
      String? heatmapUrl;
      if (result.heatmapBytes.isNotEmpty) {
        heatmapUrl = await _storage.uploadHeatmapBytes(result.heatmapBytes, user.id);
      }

      setState(() => _statusText = 'Menyimpan data ke database...');

      // 3. Insert ke Supabase PostgreSQL
      final exam = ExaminationModel(
        id:             '',
        patientId:      _selectedPatient!.id,
        patientName:    _selectedPatient!.name,
        xrayUrl:        xrayUrl,
        heatmapUrl:     heatmapUrl,
        label:          result.label,
        confidence:     result.confidence,
        recommendation: result.recommendation,
        createdBy:      user.id,
        createdAt:      DateTime.now(),
      );
      final saved = await _svc.addExamination(exam);

      // Log keberhasilan scan
      try {
        await _svc.addScanLog(ScanLogModel(
          id: '',
          userId: user.id,
          userName: user.name,
          patientId: _selectedPatient!.id,
          patientName: _selectedPatient!.name,
          status: 'berhasil',
          examId: saved.id,
          createdAt: DateTime.now(),
        ));
      } catch (_) {}

      // Kirim notifikasi email setiap scan berhasil (TB Positif maupun Normal)
      // Label ditentukan dari confidence >= threshold, sama seperti tampilan di app
      final emailLabel = saved.confidence >= AppConstants.confidenceThreshold
          ? 'TB POSITIF'
          : 'NORMAL';
      try {
        await ApiService.sendScanResultEmail(
          toEmail:        user.email,
          patientName:    saved.patientName,
          label:          emailLabel,
          confidence:     saved.confidence,
          recommendation: saved.recommendation,
        );
      } catch (_) {}

      setState(() => _analyzing = false);
      if (mounted) Navigator.pushReplacementNamed(context, '/result', arguments: saved);

    } catch (e) {
      setState(() => _analyzing = false);
      // Log kegagalan pada catch block
      if (user != null) {
        try {
          await _svc.addScanLog(ScanLogModel(
            id: '',
            userId: user.id,
            userName: user.name,
            patientId: _selectedPatient?.id,
            patientName: _selectedPatient?.name,
            status: 'gagal',
            errorMsg: e.toString(),
            createdAt: DateTime.now(),
          ));
        } catch (_) {}
      }
      if (mounted) _showSnack('Gagal menyimpan: $e', AppTheme.danger);
    }
  }

  void _showSnack(String msg, Color color) =>
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color));

  Future<void> _showPatientPicker() async {
    final userId = _auth.currentUser?.id;
    if (userId == null || !mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false, initialChildSize: 0.6, maxChildSize: 0.9,
        builder: (_, ctrl) => Column(children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4,
            decoration: BoxDecoration(
              color: AppTheme.divider, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Pilih Pasien', style: TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 16)),
              TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Pasien Baru'),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, '/patients/add')
                      .then((_) => _showPatientPicker());
                },
              ),
            ]),
          ),
          Expanded(
            // Supabase Realtime stream untuk daftar pasien
            child: StreamBuilder<List<PatientModel>>(
              stream: _svc.getPatientsStream(userId),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(
                  child: CircularProgressIndicator());
                final patients = snap.data!;
                if (patients.isEmpty) return const Center(
                  child: Text('Belum ada pasien. Tambah pasien baru.',
                    style: TextStyle(fontFamily: 'Poppins', color: AppTheme.textGray)));

                return ListView.builder(
                  controller: ctrl,
                  itemCount: patients.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                      child: Text(patients[i].name[0].toUpperCase(),
                        style: const TextStyle(color: AppTheme.primary,
                          fontWeight: FontWeight.w700))),
                    title: Text(patients[i].name, style: const TextStyle(
                      fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${patients[i].age} thn | ${patients[i].gender == "L" ? "Laki-laki" : "Perempuan"}',
                      style: const TextStyle(fontFamily: 'Poppins', fontSize: 12)),
                    onTap: () {
                      setState(() => _selectedPatient = patients[i]);
                      Navigator.pop(ctx);
                    },
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
    Scaffold(
      appBar: AppBar(title: const Text('Scan X-Ray Baru')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Pilih Pasien
          Card(
            child: ListTile(
              leading: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle),
                child: const Icon(Icons.person_rounded, color: AppTheme.accent)),
              title: Text(
                _selectedPatient?.name ?? 'Pilih Pasien',
                style: TextStyle(
                  fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                  color: _selectedPatient != null
                    ? AppTheme.textDark : AppTheme.textGray)),
              subtitle: _selectedPatient != null
                  ? Text(
                    '${_selectedPatient!.age} thn | ${_selectedPatient!.gender == "L" ? "Laki-laki" : "Perempuan"}',
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 12))
                  : const Text('Tap untuk memilih pasien', style: TextStyle(
                    fontFamily: 'Poppins', fontSize: 12, color: AppTheme.textGray)),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              onTap: _showPatientPicker,
            ),
          ),
          const SizedBox(height: 20),

          // Preview Gambar
          const Text('Foto X-Ray Paru-Paru', style: TextStyle(
            fontFamily: 'Poppins', fontWeight: FontWeight.w600,
            fontSize: 15, color: AppTheme.textDark)),
          const SizedBox(height: 8),

          Container(
            width: double.infinity, height: 280,
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.divider, width: 2),
            ),
            child: _selectedImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(_selectedImage!, fit: BoxFit.contain))
                : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.image_outlined, size: 64, color: AppTheme.divider),
                    const SizedBox(height: 12),
                    const Text('Belum ada gambar dipilih', style: TextStyle(
                      fontFamily: 'Poppins', color: AppTheme.textGray, fontSize: 13)),
                    const SizedBox(height: 4),
                    const Text('Format: JPG, PNG | Maks: 5MB', style: TextStyle(
                      fontFamily: 'Poppins', color: AppTheme.textGray, fontSize: 11)),
                  ]),
          ),
          const SizedBox(height: 14),

          Row(children: [
            Expanded(child: OutlinedButton.icon(
              icon: const Icon(Icons.photo_library_rounded),
              label: const Text('Galeri', style: TextStyle(fontFamily: 'Poppins')),
              onPressed: () => _pickImage(ImageSource.gallery),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
                side: const BorderSide(color: AppTheme.primary)),
            )),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text('Kamera', style: TextStyle(fontFamily: 'Poppins')),
              onPressed: () => _pickImage(ImageSource.camera),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
                side: const BorderSide(color: AppTheme.primary)),
            )),
          ]),
          const SizedBox(height: 28),

          PrimaryButton(
            text: 'Mulai Analisis AI',
            icon: Icons.analytics_rounded,
            onPressed: _analyze,
          ),
          const SizedBox(height: 10),
          const Text(
            '⚠️ Hasil analisis ini bersifat skrining awal dan bukan diagnosis medis resmi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Poppins', fontSize: 11,
              color: AppTheme.textGray)),
        ]),
      ),
    ),
    if (_analyzing) LoadingOverlay(message: _statusText),
  ]);
}
