// lib/models/models.dart
// Model disesuaikan dengan struktur kolom PostgreSQL Supabase (snake_case)

// ── UserModel ──────────────────────────────────────────────────────────────
class UserModel {
  final String    id;
  final String    name;
  final String    email;
  final String    role;
  final String?   faskes;
  final String?   photoUrl;
  final DateTime? birthDate;
  final DateTime  createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.faskes,
    this.photoUrl,
    this.birthDate,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
    id:        map['id']         as String,
    name:      map['name']       as String,
    email:     map['email']      as String,
    role:      map['role']       as String,
    faskes:    map['faskes']     as String?,
    photoUrl:  map['photo_url']  as String?,
    birthDate: map['birth_date'] != null
        ? DateTime.parse(map['birth_date'] as String) : null,
    createdAt: DateTime.parse(map['created_at'] as String),
  );

  Map<String, dynamic> toMap() => {
    'id':         id,
    'name':       name,
    'email':      email,
    'role':       role,
    'faskes':     faskes,
    'photo_url':  photoUrl,
    'birth_date': birthDate != null
        ? '${birthDate!.year.toString().padLeft(4,'0')}-'
          '${birthDate!.month.toString().padLeft(2,'0')}-'
          '${birthDate!.day.toString().padLeft(2,'0')}' : null,
  };
}

// ── PatientModel ───────────────────────────────────────────────────────────
class PatientModel {
  final String   id;
  final String   name;
  final String   birthPlace;
  final DateTime birthDate;
  final String   gender;     // 'L' | 'P'
  final String   createdBy;
  final DateTime createdAt;

  PatientModel({
    required this.id,
    required this.name,
    required this.birthPlace,
    required this.birthDate,
    required this.gender,
    required this.createdBy,
    required this.createdAt,
  });

  int get age {
    final today = DateTime.now();
    int a = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) a--;
    return a;
  }

  factory PatientModel.fromMap(Map<String, dynamic> map) => PatientModel(
    id:         map['id']          as String,
    name:       map['name']        as String,
    birthPlace: (map['birth_place'] as String?) ?? '',
    birthDate:  map['birth_date'] != null
        ? DateTime.parse(map['birth_date'] as String)
        : DateTime(2000),
    gender:     map['gender']      as String,
    createdBy:  map['created_by']  as String,
    createdAt:  DateTime.parse(map['created_at'] as String),
  );

  Map<String, dynamic> toInsertMap() => {
    'name':        name,
    'birth_place': birthPlace,
    'birth_date':  '${birthDate.year.toString().padLeft(4,'0')}-'
                   '${birthDate.month.toString().padLeft(2,'0')}-'
                   '${birthDate.day.toString().padLeft(2,'0')}',
    'gender':      gender,
    'created_by':  createdBy,
  };
}

// ── ScanLogModel ───────────────────────────────────────────────────────────
class ScanLogModel {
  final String  id;
  final String  userId;
  final String  userName;
  final String? patientId;
  final String? patientName;
  final String  status; // 'berhasil' | 'gagal'
  final String? errorMsg;
  final String? examId;
  final DateTime createdAt;

  ScanLogModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.patientId,
    this.patientName,
    required this.status,
    this.errorMsg,
    this.examId,
    required this.createdAt,
  });

  bool get isSuccess => status == 'berhasil';

  factory ScanLogModel.fromMap(Map<String, dynamic> map) => ScanLogModel(
    id:          map['id']           as String,
    userId:      map['user_id']      as String,
    userName:    map['user_name']    as String,
    patientId:   map['patient_id']   as String?,
    patientName: map['patient_name'] as String?,
    status:      map['status']       as String,
    errorMsg:    map['error_msg']    as String?,
    examId:      map['exam_id']      as String?,
    createdAt:   DateTime.parse(map['created_at'] as String),
  );

  Map<String, dynamic> toInsertMap() => {
    'user_id':      userId,
    'user_name':    userName,
    'patient_id':   patientId,
    'patient_name': patientName,
    'status':       status,
    'error_msg':    errorMsg,
    'exam_id':      examId,
  };
}

// ── ExaminationModel ───────────────────────────────────────────────────────
class ExaminationModel {
  final String  id;
  final String  patientId;
  final String  patientName;
  final String  xrayUrl;
  final String? heatmapUrl;
  final String  label;         // 'TB POSITIF' | 'NORMAL'
  final double  confidence;
  final String  recommendation;
  final String  createdBy;
  final DateTime createdAt;

  ExaminationModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.xrayUrl,
    this.heatmapUrl,
    required this.label,
    required this.confidence,
    required this.recommendation,
    required this.createdBy,
    required this.createdAt,
  });

  bool get isTBPositive => label == 'TB POSITIF';

  factory ExaminationModel.fromMap(Map<String, dynamic> map) => ExaminationModel(
    id:             map['id']             as String,
    patientId:      map['patient_id']     as String,
    patientName:    map['patient_name']   as String,
    xrayUrl:        map['xray_url']       as String,
    heatmapUrl:     map['heatmap_url']    as String?,
    label:          map['label']          as String,
    confidence:     (map['confidence'] as num).toDouble(),
    recommendation: map['recommendation'] as String,
    createdBy:      map['created_by']     as String,
    createdAt:      DateTime.parse(map['created_at'] as String),
  );

  Map<String, dynamic> toInsertMap() => {
    'patient_id':    patientId,
    'patient_name':  patientName,
    'xray_url':      xrayUrl,
    'heatmap_url':   heatmapUrl,
    'label':         label,
    'confidence':    confidence,
    'recommendation':recommendation,
    'created_by':    createdBy,
  };
}
