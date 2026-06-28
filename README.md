# TBScan — Supabase Edition: Setup Guide

## Perubahan Firebase → Supabase

| Komponen      | Firebase (lama)             | Supabase (baru)                       |
|---------------|-----------------------------|----------------------------------------|
| Auth          | Firebase Auth               | Supabase Auth (GoTrue)                |
| Database      | Firestore (NoSQL)           | Supabase PostgreSQL (SQL)             |
| Storage       | Firebase Storage            | Supabase Storage (S3-compatible)      |
| Realtime      | Firestore onSnapshot        | Supabase Realtime (WebSocket/Postgres)|
| Security Rules| Firestore Rules             | PostgreSQL RLS (Row Level Security)   |
| Config        | google-services.json        | SUPABASE_URL + SUPABASE_ANON_KEY      |
| Backend SDK   | firebase-admin (Python)     | supabase-py (Python)                  |
| Notifications | FCM                         | Backend SMTP (email alert TB Positif) |

---

## Arsitektur Project

```
tbscan_supabase/
├── flutter_app/
│   ├── lib/
│   │   ├── main.dart                      # Supabase.initialize() — bukan Firebase
│   │   ├── models/models.dart             # snake_case field (sesuai PostgreSQL)
│   │   ├── services/
│   │   │   ├── auth_service.dart          # Supabase Auth + Google Sign-In
│   │   │   ├── supabase_service.dart      # PostgreSQL + Realtime + Storage
│   │   │   ├── api_pdf_service.dart       # HTTP + PDF
│   │   ├── screens/ (semua screen)
│   │   ├── widgets/widgets.dart
│   │   └── utils/
│   │       └── config.dart               # SupabaseConfig dari .env
│   ├── .env                              # SUPABASE_URL + ANON_KEY + GOOGLE_WEB_CLIENT_ID
│   └── pubspec.yaml
│
├── backend/
│   ├── app.py
│   ├── .env                              # SUPABASE_URL + SERVICE_KEY + SMTP config
│   ├── requirements.txt                  # supabase-py, tidak ada firebase-admin
│   ├── models/tb_detector.py
│   ├── models/tb_mobilenetv2.h5          # Model terbaru (97% akurasi, threshold 0.79)
│   ├── routes/predict.py
│   ├── routes/notify.py                  # Kirim email notifikasi TB Positif
│   └── utils/
│       ├── supabase_client.py            # Supabase client singleton
│       └── validators.py
│
├── supabase/
│   └── migrations/
│       └── 001_initial_schema.sql        # Schema + RLS + Trigger + Storage
│
└── docker-compose.yml
```

---

## LANGKAH 1: Setup Supabase Project

1. Buka https://supabase.com → New Project
2. Beri nama: `tbscan` → pilih region: **Southeast Asia (Singapore)**
3. Catat:
   - `Project URL` → `SUPABASE_URL`
   - `anon` key   → `SUPABASE_ANON_KEY` (untuk Flutter)
   - `service_role` key → `SUPABASE_SERVICE_KEY` (untuk backend, RAHASIA!)
   - `JWT Secret` → `SUPABASE_JWT_SECRET` (opsional, untuk verifikasi token)

### Jalankan SQL Schema:
```
Supabase Dashboard → SQL Editor → New Query
→ Paste seluruh isi file: supabase/migrations/001_initial_schema.sql
→ Klik Run
```

Schema ini membuat:
- Tabel: `profiles`, `patients`, `examinations`
- View: `dashboard_stats`
- Trigger: auto-create profile saat user register
- RLS: kebijakan akses per user/role
- Storage Buckets: `xray-images`, `heatmap-images`

### Konfigurasi Auth (Email):
```
Supabase Dashboard → Authentication → Providers
→ Email: Enable ✓
→ Confirm email: OFF (untuk development) / ON (untuk production)
```

### Konfigurasi Auth (Google Sign-In):
```
1. Buka Google Cloud Console → APIs & Services → Credentials
2. Create OAuth client ID → Web application → catat Client ID & Secret
3. Buat juga OAuth client ID tipe Android (perlu SHA-1 dari keystore debug/release)
4. Supabase Dashboard → Authentication → Providers → Google
   → Enable, isi Client ID (Web) dan Client Secret dari langkah 2
5. Tambahkan Client ID (Web) ke flutter_app/.env sebagai GOOGLE_WEB_CLIENT_ID
```

---

## LANGKAH 2: Setup Flutter App

```bash
cd flutter_app/

# 1. Install dependencies
flutter pub get

# 2. Isi .env dengan nilai Supabase Anda
# Edit file: flutter_app/.env
SUPABASE_URL=https://xxxxxxxxxxxx.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI...
GOOGLE_WEB_CLIENT_ID=xxxxxxxxxxxx.apps.googleusercontent.com

# URL backend Flask:
# Emulator Android : http://10.0.2.2:5000
# Device fisik     : http://192.168.1.X:5000
# Production       : https://api.tbscan.app
BACKEND_URL=http://10.0.2.2:5000

# 3. Jalankan
flutter run

# 4. Build APK release
flutter build apk --release
```

### Tambahkan ke .gitignore:
```
flutter_app/.env
backend/.env
backend/models/*.h5
backend/models/*.tflite
```

---

## LANGKAH 3: Setup Backend

```bash
cd backend/

# Isi .env
SUPABASE_URL=https://xxxxxxxxxxxx.supabase.co
SUPABASE_SERVICE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI...  # service_role key!
MODEL_PATH=models/tb_mobilenetv2.h5
CONFIDENCE_THRESHOLD=79.0

# SMTP untuk notifikasi email (Gmail App Password, atau SMTP provider lain)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=youraccount@gmail.com
SMTP_PASSWORD=xxxx-xxxx-xxxx-xxxx
SMTP_FROM=TBScan <youraccount@gmail.com>

# Taruh model di backend/models/tb_mobilenetv2.h5

# Option A: Langsung
pip install -r requirements.txt
python app.py

# Option B: Docker
docker-compose up --build

# Test
curl http://localhost:5000/api/health
```

---

## LANGKAH 4: ML Training (sama seperti sebelumnya)

```bash
cd ml_training/
python train_model.py          # Training ~30-90 menit
python convert_to_tflite.py   # Konversi ke TFLite
cp models/tb_mobilenetv2.h5 ../backend/models/
```

---

## Fitur Supabase yang Digunakan

### Realtime (menggantikan Firestore onSnapshot):
```dart
// Supabase stream() menggunakan PostgreSQL Realtime
_client.from('examinations')
    .stream(primaryKey: ['id'])
    .eq('created_by', userId)
    .map((rows) => rows.map(ExaminationModel.fromMap).toList());
```

### RLS (menggantikan Firestore Rules):
```sql
-- Hanya user yang bisa baca data milik sendiri
CREATE POLICY "patients: bisa baca milik sendiri"
    ON public.patients FOR SELECT
    USING (created_by = auth.uid());
```

### Auth — Email/Password:
```dart
// Login
await Supabase.instance.client.auth
    .signInWithPassword(email: email, password: password);

// Register (auto-create profile via trigger)
await Supabase.instance.client.auth
    .signUp(email: email, password: password, data: {'name': name, 'role': role});

// Session otomatis tersimpan di local storage
final session = Supabase.instance.client.auth.currentSession;
```

### Auth — Google Sign-In (native + Supabase ID Token):
```dart
final googleUser = await GoogleSignIn(serverClientId: webClientId).signIn();
final googleAuth = await googleUser!.authentication;
await Supabase.instance.client.auth.signInWithIdToken(
  provider: OAuthProvider.google,
  idToken: googleAuth.idToken!,
  accessToken: googleAuth.accessToken,
);
```

### Notification Email (backend SMTP, dipanggil saat hasil TB Positif):
```dart
await ApiService.sendTbAlertEmail(
  toEmail: user.email,
  patientName: exam.patientName,
  confidence: exam.confidence,
  recommendation: exam.recommendation,
);
```
Backend (`backend/routes/notify.py`) mengirim email lewat SMTP (Gmail/lainnya)
menggunakan `smtplib` bawaan Python — tidak butuh layanan berbayar.

### Storage (menggantikan Firebase Storage):
```dart
// Upload
await _client.storage.from('xray-images')
    .uploadBinary('$userId/$fileId.jpg', bytes);

// Public URL
_client.storage.from('xray-images').getPublicUrl(path);
```

---

## Catatan Penting

⚠️  **Jangan commit .env** — Simpan kredensial Supabase di .env, bukan di kode

⚠️  **Service Role Key** — Hanya untuk backend server, JANGAN masukkan ke Flutter app

⚠️  **Model ML** — `backend/models/tb_mobilenetv2.h5` adalah hasil training terbaru
    (akurasi 97%, threshold optimal F1 = 0.79 / 79%)

⚠️  **Email Confirm** — Untuk development, matikan di Supabase Dashboard → Auth → Settings

⚠️  **SMTP Gmail** — Gunakan App Password (bukan password akun biasa), aktifkan
    2-Step Verification dulu di akun Google pengirim

⚠️  **Indexes** — Sudah dibuat di schema SQL untuk performa query optimal
