import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../utils/config.dart';

class PredictionResult {
  final String label;
  final double confidence;
  final List<int> heatmapBytes;
  final String recommendation;
  final bool success;
  final String? error;

  PredictionResult({
    required this.label,
    required this.confidence,
    required this.heatmapBytes,
    required this.recommendation,
    required this.success,
    this.error,
  });
}

class ApiService {
  static Future<bool> checkHealth() async {
    try {
      final res = await http
          .get(Uri.parse('${SupabaseConfig.backendUrl}${AppConstants.healthEndpoint}'))
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<PredictionResult> predict(File imageFile) async {
    try {
      final uri = Uri.parse('${SupabaseConfig.backendUrl}${AppConstants.predictEndpoint}');
      final request = http.MultipartRequest('POST', uri);
      request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      request.headers['Accept'] = 'application/json';

      final streamed = await request.send().timeout(AppConstants.apiTimeout);
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final heatmapBase64 = data['heatmap_base64'] as String?;
        final heatmapBytes = (heatmapBase64 != null && heatmapBase64.isNotEmpty)
            ? base64Decode(heatmapBase64)
            : <int>[];

        return PredictionResult(
          label: data['label'] as String,
          confidence: (data['confidence'] as num).toDouble(),
          heatmapBytes: heatmapBytes,
          recommendation: data['recommendation'] as String,
          success: true,
        );
      }

      final err = json.decode(response.body);
      return PredictionResult(
        label: '',
        confidence: 0,
        heatmapBytes: const [],
        recommendation: '',
        success: false,
        error: err['message'] ?? 'Server error ${response.statusCode}',
      );
    } catch (e) {
      return PredictionResult(
        label: '',
        confidence: 0,
        heatmapBytes: const [],
        recommendation: '',
        success: false,
        error: 'Koneksi gagal: ${e.toString()}',
      );
    }
  }

  // ── Notifikasi Email (TB Positif) ──────────────────────────────────────
  // Dipanggil dari scan_screen.dart setelah hasil pemeriksaan disimpan dan
  // labelnya TB POSITIF. Backend Flask yang mengirim emailnya lewat SMTP.
  static Future<bool> sendScanResultEmail({
    required String toEmail,
    required String patientName,
    required String label,
    required double confidence,
    required String recommendation,
  }) async {
    try {
      final uri = Uri.parse('${SupabaseConfig.backendUrl}${AppConstants.notifyEndpoint}');
      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'to_email':       toEmail,
          'patient_name':   patientName,
          'label':          label,
          'confidence':     confidence,
          'recommendation': recommendation,
        }),
      ).timeout(const Duration(seconds: 15));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
