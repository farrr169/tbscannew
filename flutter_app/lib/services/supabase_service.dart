import 'dart:io';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../utils/config.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  // ── PATIENTS ──────────────────────────────────────────────────────────────

  Future<PatientModel> addPatient(PatientModel patient) async {
    final data = await _client
        .from(AppConstants.patientsTable)
        .insert(patient.toInsertMap())
        .select()
        .single();
    return PatientModel.fromMap(data);
  }

  Future<void> updatePatient(PatientModel patient) async {
    await _client
        .from(AppConstants.patientsTable)
        .update(patient.toInsertMap())
        .eq('id', patient.id);
  }

  Future<void> deletePatient(String id) async {
    await _client
        .from(AppConstants.patientsTable)
        .delete()
        .eq('id', id);
  }

  Stream<List<PatientModel>> getPatientsStream(String userId) {
    return _client
        .from(AppConstants.patientsTable)
        .stream(primaryKey: ['id'])
        .eq('created_by', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((r) => PatientModel.fromMap(r)).toList());
  }

  Future<PatientModel?> getPatient(String id) async {
    final data = await _client
        .from(AppConstants.patientsTable)
        .select()
        .eq('id', id)
        .maybeSingle();
    if (data == null) return null;
    return PatientModel.fromMap(data);
  }

  Future<List<PatientModel>> searchPatients(String userId, String query) async {
    final data = await _client
        .from(AppConstants.patientsTable)
        .select()
        .eq('created_by', userId)
        .ilike('name', '%$query%')
        .order('name');
    return (data as List).map((r) => PatientModel.fromMap(r)).toList();
  }

  // ── EXAMINATIONS ──────────────────────────────────────────────────────────

  Future<ExaminationModel> addExamination(ExaminationModel exam) async {
    final data = await _client
        .from(AppConstants.examinationsTable)
        .insert(exam.toInsertMap())
        .select()
        .single();
    return ExaminationModel.fromMap(data);
  }

  /// Stream real-time pemeriksaan. Supabase stream() hanya support 1 .eq() filter;
  /// gunakan getExaminationsByPatient() jika butuh 2 filter sekaligus.
  Stream<List<ExaminationModel>> getExaminationsStream({
    String? userId,
    String? patientId,
  }) {
    final base = _client
        .from(AppConstants.examinationsTable)
        .stream(primaryKey: ['id']);

    if (userId != null) {
      return base
          .eq('created_by', userId)
          .order('created_at', ascending: false)
          .map((rows) => rows.map((r) => ExaminationModel.fromMap(r)).toList());
    } else if (patientId != null) {
      return base
          .eq('patient_id', patientId)
          .order('created_at', ascending: false)
          .map((rows) => rows.map((r) => ExaminationModel.fromMap(r)).toList());
    } else {
      return base
          .order('created_at', ascending: false)
          .map((rows) => rows.map((r) => ExaminationModel.fromMap(r)).toList());
    }
  }

  Future<List<ExaminationModel>> getExaminationsByPatient(
      String patientId, String userId) async {
    final data = await _client
        .from(AppConstants.examinationsTable)
        .select()
        .eq('patient_id', patientId)
        .eq('created_by', userId)
        .order('created_at', ascending: false);
    return (data as List).map((r) => ExaminationModel.fromMap(r)).toList();
  }

  // ── DASHBOARD STATS ───────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboardStats(String userId) async {
    final data = await _client
        .from('dashboard_stats')
        .select()
        .eq('created_by', userId)
        .maybeSingle();

    if (data == null) {
      return {'total_scans': 0, 'tb_positive': 0, 'total_normal': 0, 'tb_rate_percent': 0.0};
    }
    return {
      'total':       data['total_scans']      ?? 0,
      'tb_positive': data['tb_positive']      ?? 0,
      'normal':      data['total_normal']     ?? 0,
      'rate':        (data['tb_rate_percent'] ?? 0.0).toDouble(),
    };
  }

  // ── PROFILE ───────────────────────────────────────────────────────────────

  Future<UserModel?> getProfile(String userId) async {
    final data = await _client
        .from(AppConstants.profilesTable)
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return UserModel.fromMap(data);
  }

  // ── ADMIN: KELOLA AKUN ────────────────────────────────────────────────────

  Future<List<UserModel>> getAllProfiles() async {
    final data = await _client
        .from(AppConstants.profilesTable)
        .select()
        .order('name');
    return (data as List).map((r) => UserModel.fromMap(r)).toList();
  }

  Future<void> updateProfileByAdmin(String userId, String name) async {
    await _client
        .from(AppConstants.profilesTable)
        .update({'name': name})
        .eq('id', userId);
  }

  Future<void> deleteUserByAdmin(String userId) async {
    await _client.rpc('admin_delete_user',
        params: {'target_user_id': userId});
  }

  Future<bool> verifyUserForReset(String email, DateTime birthDate) async {
    final dateStr = _fmtDate(birthDate);
    final result = await _client.rpc('verify_user_for_reset', params: {
      'user_email':      email,
      'user_birth_date': dateStr,
    });
    return result as bool? ?? false;
  }

  Future<bool> resetPasswordWithVerification(
      String email, DateTime birthDate, String newPassword) async {
    final result = await _client.rpc('reset_password_with_verification', params: {
      'user_email':       email,
      'user_birth_date':  _fmtDate(birthDate),
      'new_password':     newPassword,
    });
    return result as bool? ?? false;
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4,'0')}-'
      '${d.month.toString().padLeft(2,'0')}-'
      '${d.day.toString().padLeft(2,'0')}';

  // ── ADMIN: KELOLA SCAN DATA ───────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllExaminationsAdmin() async {
    final data = await _client
        .from(AppConstants.examinationsTable)
        .select('*, profiles(name)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<void> deleteExamination(String examId,
      {String? xrayUrl, String? heatmapUrl}) async {
    // Hapus file storage jika ada
    if (xrayUrl != null && xrayUrl.isNotEmpty) {
      try {
        final path = _extractStoragePath(xrayUrl, AppConstants.xrayBucket);
        if (path.isNotEmpty) {
          await _client.storage
              .from(AppConstants.xrayBucket)
              .remove([path]);
        }
      } catch (_) {}
    }
    if (heatmapUrl != null && heatmapUrl.isNotEmpty) {
      try {
        final path = _extractStoragePath(heatmapUrl, AppConstants.heatmapBucket);
        if (path.isNotEmpty) {
          await _client.storage
              .from(AppConstants.heatmapBucket)
              .remove([path]);
        }
      } catch (_) {}
    }
    await _client
        .from(AppConstants.examinationsTable)
        .delete()
        .eq('id', examId);
  }

  String _extractStoragePath(String url, String bucket) {
    final marker = '/object/public/$bucket/';
    final idx = url.indexOf(marker);
    if (idx == -1) return '';
    return url.substring(idx + marker.length);
  }

  // ── ADMIN: KELOLA PASIEN ──────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllPatientsAdmin() async {
    final data = await _client
        .from(AppConstants.patientsTable)
        .select('*, profiles(name)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data as List);
  }

  Future<void> adminUpdatePatient(PatientModel patient) async {
    await _client
        .from(AppConstants.patientsTable)
        .update(patient.toInsertMap())
        .eq('id', patient.id);
  }

  Future<void> adminDeletePatient(String patientId) async {
    await _client
        .from(AppConstants.patientsTable)
        .delete()
        .eq('id', patientId);
  }

  // ── ADMIN: STATISTIK ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAdminStats() async {
    final data = await _client
        .from('admin_scan_stats')
        .select()
        .maybeSingle();

    if (data == null) {
      return {
        'total_scan': 0,
        'total_berhasil': 0,
        'total_gagal': 0,
        'total_pengguna_aktif': 0,
      };
    }
    return {
      'total_scan':           data['total_scan']           ?? 0,
      'total_berhasil':       data['total_berhasil']       ?? 0,
      'total_gagal':          data['total_gagal']          ?? 0,
      'total_pengguna_aktif': data['total_pengguna_aktif'] ?? 0,
    };
  }

  // ── SCAN LOGS ─────────────────────────────────────────────────────────────

  Future<void> addScanLog(ScanLogModel log) async {
    await _client
        .from(AppConstants.scanLogsTable)
        .insert(log.toInsertMap());
  }

  Stream<List<ScanLogModel>> getScanLogsStream() {
    return _client
        .from(AppConstants.scanLogsTable)
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map((r) => ScanLogModel.fromMap(r)).toList());
  }
}


class StorageService {
  final SupabaseClient _client = Supabase.instance.client;
  final _uuid = const Uuid();

  Future<String> uploadXray(File file, String userId) async {
    final fileId = _uuid.v4();
    final ext    = file.path.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final mime   = ext == 'png' ? 'image/png' : 'image/jpeg';
    final path   = '$userId/$fileId.$ext';
    final bytes  = await file.readAsBytes();

    await _client.storage
        .from(AppConstants.xrayBucket)
        .uploadBinary(path, bytes,
            fileOptions: FileOptions(contentType: mime, upsert: false));

    return _client.storage
        .from(AppConstants.xrayBucket)
        .getPublicUrl(path);
  }

  Future<String> uploadHeatmapBytes(List<int> bytes, String userId) async {
    final fileId = _uuid.v4();
    final path   = '$userId/$fileId.jpg';

    await _client.storage
        .from(AppConstants.heatmapBucket)
        .uploadBinary(path, Uint8List.fromList(bytes),
            fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false));

    return _client.storage
        .from(AppConstants.heatmapBucket)
        .getPublicUrl(path);
  }

  Future<void> deleteFile(String bucket, String path) async {
    await _client.storage.from(bucket).remove([path]);
  }

  Future<String> getSignedUrl(String bucket, String path,
      {int expiresIn = 3600}) async {
    return await _client.storage
        .from(bucket)
        .createSignedUrl(path, expiresIn);
  }
}
