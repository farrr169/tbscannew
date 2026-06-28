import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../services/pdf_service.dart';
import '../utils/config.dart';
import '../widgets/widgets.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final _auth = AuthService();
  final _svc  = SupabaseService();
  bool       _exporting = false;
  UserModel? _medisUser;

  @override
  void initState() {
    super.initState();
    _loadMedis();
  }

  Future<void> _loadMedis() async {
    try {
      _medisUser = await _auth.getCurrentProfile();
    } catch (_) {}
    // Fallback ke auth metadata jika profile DB belum ada
    if (_medisUser == null) {
      final user = _auth.currentUser;
      if (user != null) {
        final meta = user.userMetadata;
        _medisUser = UserModel(
          id:        user.id,
          name:      meta?['name']  as String? ??
                     user.email?.split('@').first ?? 'Unknown',
          email:     user.email ?? '',
          role:      meta?['role']  as String? ?? 'tenaga_medis',
          createdAt: DateTime.now(),
        );
      }
    }
    if (mounted) setState(() {});
  }

  Future<Uint8List?> _fetchImageBytes(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final res = await http.get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) return res.bodyBytes;
    } catch (_) {}
    return null;
  }

  Future<void> _exportPdf(ExaminationModel exam) async {
    setState(() => _exporting = true);
    try {
      final patient = await _svc.getPatient(exam.patientId);
      if (patient == null) throw Exception('Data pasien tidak ditemukan');

      // Download gambar dari Supabase Storage
      final xrayBytes    = await _fetchImageBytes(exam.xrayUrl);
      final heatmapBytes = await _fetchImageBytes(exam.heatmapUrl);

      final effectiveIsPos = exam.confidence >= AppConstants.confidenceThreshold;

      final pdfBytes = await PdfService.generateReport(
        exam:                  exam,
        patient:               patient,
        medis:                 _medisUser,
        isEffectivelyPositive: effectiveIsPos,
        xrayBytes:             xrayBytes,
        heatmapBytes:          heatmapBytes,
      );

      // Buka dialog print/save langsung (tanpa share)
      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'TBScan_${exam.patientName.replaceAll(' ', '_')}'
              '_${exam.id.substring(0, 8)}.pdf',
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Export gagal: $e'),
        backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exam      = ModalRoute.of(context)!.settings.arguments as ExaminationModel;
    // confidence >= 75% → TB POSITIF, < 75% → NORMAL (sesuai backend)
    final isPos     = exam.confidence >= AppConstants.confidenceThreshold;
    final mainColor = isPos ? AppTheme.danger : AppTheme.success;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Analisis'),
        actions: [
          IconButton(
            icon: _exporting
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf_rounded),
            onPressed: _exporting ? null : () => _exportPdf(exam),
            tooltip: 'Download PDF',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [

          Center(child: ResultBadge(isPositive: isPos)),
          const SizedBox(height: 8),
          Center(child: Text(
            'Confidence: ${exam.confidence.toStringAsFixed(1)}%',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700,
              fontSize: 20, color: mainColor))),
          const SizedBox(height: 4),
          Center(child: Text(exam.patientName, style: const TextStyle(
            fontFamily: 'Poppins', fontSize: 14, color: AppTheme.textGray))),
          const SizedBox(height: 20),

          // Progress bar confidence
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: mainColor.withValues(alpha: 0.1),
                blurRadius: 10, offset: const Offset(0, 4))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tingkat Kepercayaan Model', style: TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                fontSize: 13, color: AppTheme.textDark)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: exam.confidence / 100, minHeight: 16,
                  backgroundColor: AppTheme.divider,
                  valueColor: AlwaysStoppedAnimation<Color>(mainColor))),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('0%', style: TextStyle(fontFamily: 'Poppins',
                  fontSize: 11, color: AppTheme.textGray)),
                Text('${exam.confidence.toStringAsFixed(1)}%', style: TextStyle(
                  fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                  fontSize: 13, color: mainColor)),
                const Text('100%', style: TextStyle(fontFamily: 'Poppins',
                  fontSize: 11, color: AppTheme.textGray)),
              ]),
            ]),
          ),
          const SizedBox(height: 16),

          // Gambar X-Ray & Heatmap
          Row(children: [
            Expanded(child: _NetImageCard(
              label: 'X-Ray Original',
              url:   exam.xrayUrl,
              icon:  Icons.image_rounded,
              color: AppTheme.primary)),
            const SizedBox(width: 12),
            Expanded(child: _NetImageCard(
              label: 'Grad-CAM Heatmap',
              url:   exam.heatmapUrl,
              icon:  Icons.local_fire_department_rounded,
              color: AppTheme.warning)),
          ]),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.warning.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.warning.withValues(alpha: 0.3))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline_rounded,
                color: AppTheme.warning, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(
                'Heatmap Grad-CAM menunjukkan area yang menjadi fokus model AI. '
                'Warna merah/kuning = aktivasi tinggi yang berkontribusi pada prediksi.',
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 11,
                  color: AppTheme.textGray))),
            ]),
          ),
          const SizedBox(height: 16),

          // Rekomendasi
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isPos
                  ? AppTheme.danger.withValues(alpha: 0.06)
                  : AppTheme.success.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: mainColor.withValues(alpha: 0.3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.medical_services_rounded, color: mainColor, size: 18),
                const SizedBox(width: 8),
                Text('Rekomendasi', style: TextStyle(fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700, fontSize: 14, color: mainColor)),
              ]),
              const SizedBox(height: 8),
              Text(exam.recommendation, style: const TextStyle(
                fontFamily: 'Poppins', fontSize: 13, color: AppTheme.textDark)),
            ]),
          ),
          const SizedBox(height: 16),

          // Tenaga medis yang menangani
          if (_medisUser != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.2))),
              child: Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle),
                  child: const Icon(Icons.medical_information_rounded,
                    color: AppTheme.primary, size: 22)),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tenaga Medis yang Menangani',
                      style: TextStyle(fontFamily: 'Poppins',
                        fontSize: 11, color: AppTheme.textGray)),
                    Text(_medisUser!.name, style: const TextStyle(
                      fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                      fontSize: 14, color: AppTheme.textDark)),
                    if (_medisUser!.faskes != null &&
                        _medisUser!.faskes!.isNotEmpty)
                      Text(_medisUser!.faskes!, style: const TextStyle(
                        fontFamily: 'Poppins', fontSize: 12,
                        color: AppTheme.textGray)),
                  ],
                )),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // Disclaimer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppTheme.warning.withValues(alpha: 0.4))),
            child: const Text(
              '⚠️ DISCLAIMER: Hasil ini adalah skrining awal AI, bukan diagnosis '
              'medis resmi. Konsultasikan dengan dokter untuk pemeriksaan lanjutan.',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 11,
                color: Colors.brown),
              textAlign: TextAlign.center),
          ),
          const SizedBox(height: 20),

          PrimaryButton(
            text:      'Download Laporan PDF',
            icon:      Icons.download_rounded,
            loading:   _exporting,
            onPressed: () => _exportPdf(exam),
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            text:      'Scan Baru',
            icon:      Icons.add_circle_outline_rounded,
            color:     AppTheme.accent,
            onPressed: () => Navigator.pushReplacementNamed(context, '/scan'),
          ),
        ]),
      ),
    );
  }
}

class _NetImageCard extends StatelessWidget {
  final String  label;
  final String? url;
  final IconData icon;
  final Color    color;
  const _NetImageCard({required this.label, this.url,
    required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppTheme.divider)),
    child: Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(12))),
        child: Row(children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontFamily: 'Poppins', fontSize: 11,
            fontWeight: FontWeight.w600, color: color)),
        ]),
      ),
      ClipRRect(
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(12)),
        child: url != null
            ? CachedNetworkImage(
                imageUrl: url!, height: 160,
                width: double.infinity, fit: BoxFit.cover,
                placeholder: (_, __) => Container(height: 160,
                  color: AppTheme.bgLight,
                  child: const Center(
                    child: CircularProgressIndicator())),
                errorWidget: (_, __, ___) => Container(height: 160,
                  color: AppTheme.bgLight,
                  child: const Icon(Icons.broken_image_outlined,
                    size: 40, color: AppTheme.divider)))
            : Container(height: 160, color: AppTheme.bgLight,
                child: const Icon(Icons.image_not_supported_outlined,
                  size: 40, color: AppTheme.divider)),
      ),
    ]),
  );
}
