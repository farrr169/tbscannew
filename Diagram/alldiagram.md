# 📋 TBScan — Rancangan Diagram UML
**Identifikasi Citra Medis Paru-Paru untuk Deteksi Tuberkulosis**  
**dengan Explainable Deep Learning Berbasis Mobile**

> 💡 **Cara Buka di VS Code:**
> 1. Install extension: **Markdown Preview Enhanced** (Yiyi Wang) — [marketplace](https://marketplace.visualstudio.com/items?itemName=shd101wyy.markdown-preview-enhanced)
> 2. Buka file ini → tekan `Ctrl+Shift+V` (preview) atau klik kanan → *Open Preview to the Side*
> 3. Semua diagram Mermaid akan ter-render otomatis ✅

---

## Tech Stack

| Layer | Teknologi |
|-------|-----------|
| Mobile App | Flutter 3.x + Dart |
| Backend API | Python Flask 3.0 + Docker (VPS: 43.134.112.117:5000) |
| AI Engine | TensorFlow 2.15 + MobileNetV2 + Grad-CAM |
| Database | Supabase PostgreSQL + Auth + Storage + Realtime |
| Threshold AI | ≥ 75% → TB POSITIF \| < 75% → NORMAL |

---

## D.1 — Use Case Diagram

```mermaid
graph TB
    subgraph SISTEM["🏥 SISTEM TBSCAN"]
        subgraph UC_TM["USE CASES — TENAGA MEDIS"]
            UC01["UC-01\nLogin & Logout"]
            UC02["UC-02\nManajemen Data Pasien"]
            UC03["UC-03\nUpload Citra X-Ray"]
            UC04["UC-04\nAnalisis AI & Prediksi TB"]
            UC05["UC-05\nVisualisasi Grad-CAM"]
            UC06["UC-06\nLihat Hasil Pemeriksaan"]
            UC07["UC-07\nLihat Riwayat Pemeriksaan"]
            UC08["UC-08\nEkspor Laporan PDF"]
            UC09["UC-09\nInformasi Edukasi TB"]
        end

        subgraph UC_ADM["USE CASES — ADMIN (+ semua UC Tenaga Medis)"]
            UC10["UC-10\nKelola Akun Pengguna"]
            UC11["UC-11\nKonfigurasi Threshold AI\n(default: 75%)"]
            UC12["UC-12\nLihat Statistik Global"]
            UC13["UC-13\nKelola Master Data Sistem"]
        end
    end

    TM(["👨‍⚕️\nTenaga\nMedis"])
    ADM(["👤\nAdmin"])

    TM --> UC01
    TM --> UC02
    TM --> UC03
    TM --> UC04
    TM --> UC06
    TM --> UC07
    TM --> UC09

    ADM --> UC10
    ADM --> UC11
    ADM --> UC12
    ADM --> UC13
    ADM -.->|generalisasi| TM

    UC04 -->|«include»| UC05
    UC04 -->|«include»| UC03
    UC06 -->|«extend»| UC08
    UC07 -->|«include»| UC01

    style TM fill:#DCFCE7,stroke:#166534,color:#166534
    style ADM fill:#DBEAFE,stroke:#1565C0,color:#1565C0
    style UC_TM fill:#F0FFF4,stroke:#0D9488
    style UC_ADM fill:#EFF6FF,stroke:#1565C0
```

---

## D.2 — Class Diagram

```mermaid
classDiagram
    class UserModel {
        +String id
        +String name
        +String email
        +String role
        +String? faskes
        +String? photoUrl
        +DateTime createdAt
        +fromMap(map) UserModel$
        +toMap() Map
    }

    class PatientModel {
        +String id
        +String name
        +int age
        +String gender
        +String? address
        +String? phone
        +String createdBy
        +DateTime createdAt
        +fromMap(map) PatientModel$
        +toInsertMap() Map
    }

    class ExaminationModel {
        +String id
        +String patientId
        +String patientName
        +String xrayUrl
        +String? heatmapUrl
        +String label
        +double confidence
        +String recommendation
        +String createdBy
        +DateTime createdAt
        +fromMap(map) ExaminationModel$
        +toInsertMap() Map
        +isTBPositive() bool
    }

    class AuthService {
        -SupabaseClient client
        +getCurrentProfile() UserModel?
        +signIn(email, pass) AuthResponse
        +signUp(email, pass, ...) AuthResponse
        +signOut() void
        +resetPassword(email) void
    }

    class SupabaseService {
        -SupabaseClient client
        +addPatient(p) PatientModel
        +getPatientsStream(uid) Stream
        +getPatient(id) PatientModel?
        +addExamination(e) ExaminationModel
        +getExaminationsStream() Stream
        +getDashboardStats(uid) Map
    }

    class StorageService {
        -SupabaseClient client
        -Uuid uuid
        +uploadXray(file, uid) String
        +uploadHeatmapBytes(bytes, uid) String
        +deleteFile(bucket, path) void
        +getSignedUrl(bucket, path) String
    }

    class ApiService {
        <<static>>
        +checkHealth()$ bool
        +predict(imageFile)$ PredictionResult
    }

    class PdfService {
        <<static>>
        +generateReport(exam, patient, ...)$ Uint8List
    }

    class TBDetector {
        -KerasModel model
        -KerasModel grad_model
        -int IMG_SIZE = 224
        -String GRADCAM_LAYER
        +preprocess(bytes) ndarray
        +predict(tensor) dict
        +generate_gradcam(tensor, bytes) bytes
        +analyze(bytes) dict
    }

    UserModel "1" --> "*" ExaminationModel : creates
    PatientModel "1" --> "*" ExaminationModel : has
    AuthService ..> UserModel : manages
    SupabaseService ..> PatientModel : CRUD
    SupabaseService ..> ExaminationModel : CRUD
    StorageService ..> ExaminationModel : stores URLs
    ApiService ..> TBDetector : calls via HTTP
    PdfService ..> ExaminationModel : uses data
```

---

## D.3 — Sequence Diagram (Alur Aplikasi Mobile / User Flow)

```mermaid
sequenceDiagram
    autonumber
    actor TK as 👨‍⚕️ Tenaga Kesehatan
    participant APP as 📱 Mobile App<br/>(Flutter)
    participant API as ⚙️ Backend API<br/>(Flask · VPS)
    participant SB as 🗄️ Supabase<br/>(PostgreSQL · Storage)

    %% ── LOGIN ─────────────────────────────────────────────────────────────
    TK->>APP: Buka Aplikasi & Login
    APP->>SB: signInWithPassword(email, password)
    SB-->>APP: Session JWT / Success
    Note over APP: Simpan session JWT lokal<br/>Redirect ke Dashboard

    %% ── PILIH PASIEN ──────────────────────────────────────────────────────
    TK->>APP: Pilih / Buat Data Pasien
    APP->>SB: INSERT → tabel patients (PostgreSQL)
    SB-->>APP: Stream real-time update daftar pasien

    %% ── UPLOAD X-RAY ──────────────────────────────────────────────────────
    TK->>APP: Upload Foto X-Ray (Kamera / Galeri)
    APP->>APP: Validasi Format (JPG/PNG) & Ukuran (≤ 5MB)
    Note over APP: Preview gambar tampil di layar

    %% ── ANALISIS AI ───────────────────────────────────────────────────────
    TK->>APP: Tekan Tombol 'Mulai Analisis AI'
    APP->>API: POST /api/predict (multipart image)
    Note over API: 1. Preprocessing:<br/>   BGR→RGB · resize 224×224<br/>   normalisasi /255<br/>2. Inferensi MobileNetV2<br/>3. Generate Grad-CAM Heatmap<br/>   (GradientTape · JET colormap<br/>    alpha blend 0.4)

    %% ── RETURN HASIL ──────────────────────────────────────────────────────
    alt Confidence ≥ 75%
        API-->>APP: Return JSON {label: "TB POSITIF",<br/>confidence, heatmap_base64, recommendation}
    else Confidence < 75%
        API-->>APP: Return JSON {label: "NORMAL",<br/>confidence, heatmap_base64, recommendation}
    end

    %% ── TAMPIL HASIL ──────────────────────────────────────────────────────
    APP-->>TK: Tampil Hasil Diagnosis & Grad-CAM Heatmap
    Note over APP,TK: Badge label · Confidence bar<br/>X-Ray original + Heatmap berdampingan<br/>Rekomendasi klinis · Disclaimer medis

    %% ── SIMPAN HASIL ──────────────────────────────────────────────────────
    APP->>SB: Upload X-Ray → Storage (xray-images)
    APP->>SB: Upload Heatmap → Storage (heatmap-images)
    APP->>SB: INSERT ExaminationModel → tabel examinations
    SB-->>APP: Dashboard statistik auto-update (Realtime WebSocket)

    %% ── EXPORT PDF (OPSIONAL) ─────────────────────────────────────────────
    opt Export Laporan PDF
        TK->>APP: Tekan Tombol Export PDF
        APP->>APP: Generate PDF (data pasien + hasil +<br/>X-Ray + Grad-CAM + rekomendasi)
        APP-->>TK: Android Share Sheet → WhatsApp / Email / Simpan
    end
```

---

## D.4 — Activity Diagram

```mermaid
flowchart TD
    START(["● START"])
    A1["Buka Aplikasi\nSplash Screen 2 detik"]
    D1{{"Cek Session\nSupabase"}}
    A2["Login Screen\nsignInWithPassword()"]
    A3["Dashboard\nStatistik real-time"]
    A4["Pilih Menu\n'Scan Baru'"]
    A5["Pilih Pasien\nBottom Sheet Modal"]
    D2{{"Pasien\nAda?"}}
    A6["Buat Pasien Baru\nINSERT PostgreSQL"]
    A7["Upload X-Ray\nGaleri / Kamera"]
    D3{{"Gambar\nValid?"}}
    A8["Tampil Error\nFormat / Ukuran"]
    A9["Preview Gambar\ndi Layar"]
    A10["Tekan 'Mulai\nAnalisis AI'"]
    A11["Loading Overlay\nPOST /api/predict"]
    A12["Backend: Preprocessing\nInference MobileNetV2\nGrad-CAM Computation"]
    D4{{"Confidence\n≥ 75%?"}}
    A13["Label: TB POSITIF 🔴\nReturn JSON + Heatmap"]
    A14["Label: NORMAL 🟢\nReturn JSON + Heatmap"]
    A15["Tampil Hasil:\nBadge · Confidence · Heatmap\nRekomendasi Klinis"]
    A16["Upload ke Supabase Storage\nINSERT ke PostgreSQL"]
    D5{{"Export\nPDF?"}}
    A17["Generate PDF\nAndroid Share Sheet"]
    END(["⬛ END"])

    START --> A1 --> D1
    D1 -->|"Ada session"| A3
    D1 -->|"Tidak ada"| A2 --> A3
    A3 --> A4 --> A5 --> D2
    D2 -->|"Tidak"| A6 --> A7
    D2 -->|"Ya"| A7
    A7 --> D3
    D3 -->|"Tidak valid"| A8 --> A7
    D3 -->|"Valid"| A9 --> A10 --> A11 --> A12 --> D4
    D4 -->|"Ya"| A13 --> A15
    D4 -->|"Tidak"| A14 --> A15
    A15 --> A16 --> D5
    D5 -->|"Ya"| A17 --> END
    D5 -->|"Tidak"| END

    style START fill:#1565C0,color:#fff,stroke:#1565C0
    style END   fill:#1F3864,color:#fff,stroke:#1F3864
    style D1    fill:#FEF9C3,stroke:#D97706
    style D2    fill:#FEF9C3,stroke:#D97706
    style D3    fill:#FEF9C3,stroke:#D97706
    style D4    fill:#FEF9C3,stroke:#D97706
    style D5    fill:#FEF9C3,stroke:#D97706
    style A13   fill:#FEE2E2,stroke:#B91C1C
    style A14   fill:#DCFCE7,stroke:#166534
    style A8    fill:#FEE2E2,stroke:#B91C1C
```

---

## D.5 — Component Diagram

```mermaid
graph TB
    subgraph MOBILE["📱 LAYER 1 — Mobile App (Flutter 3.x)"]
        UI["UI Layer\n• Screens\n• Widgets\n• AppTheme"]
        SM["State Management\n• Provider\n• StreamBuilder\n• FutureBuilder"]
        SVC["Service Layer\n• AuthService\n• SupabaseService\n• StorageService\n• ApiService\n• PdfService"]
    end

    subgraph BACKEND["🖥️ LAYER 2 — Backend Flask (VPS Ubuntu)"]
        FLASK["Flask App\n• POST /api/predict\n• GET /api/health\n• Gunicorn WSGI\n  port 5000"]
        AI["🤖 LAYER 3 — AI Engine\n• TBDetector\n• MobileNetV2 H5\n• Grad-CAM\n• OpenCV"]
        FLASK --- AI
    end

    subgraph SUPABASE["☁️ LAYER 4 — Supabase BaaS (Singapore)"]
        AUTH["GoTrue Auth\n• Email/Password\n• JWT tokens"]
        DB["PostgreSQL DB\n• profiles table\n• patients table\n• examinations table\n• RLS Policies\n• dashboard_stats view"]
        STORE["Storage S3\n• xray-images\n• heatmap-images"]
        RT["Realtime\nWebSocket WAL"]
    end

    UI --> SM --> SVC
    SVC -->|"HTTPS REST\nPOST /api/predict"| FLASK
    SVC -->|"Supabase Flutter SDK\nauth + db + storage"| AUTH
    SVC --> DB
    SVC --> STORE
    RT -->|"WebSocket stream"| SM

    style MOBILE   fill:#F0F7FF,stroke:#1565C0
    style BACKEND  fill:#F0FFFE,stroke:#0D9488
    style SUPABASE fill:#F5F0FF,stroke:#5B21B6
    style AI       fill:#FFFBF0,stroke:#C2410C
```

---

## D.6 — Deployment Diagram

```mermaid
graph LR
    subgraph DEVICE["📱 Android Device\n(Tenaga Kesehatan)"]
        APK["TBScan.apk ~38MB\n────────────────\n• Flutter Engine\n• Supabase Flutter SDK\n• TFLite Runtime\n• tb_model_int8.tflite\n• HTTP Client Dio\n────────────────\nAndroid 7.0+ (API 24+)"]
    end

    subgraph VPS["🖥️ VPS Ubuntu 24.04\nIP: 43.134.112.117"]
        DOCKER["Docker Container\ntbscan_backend\n────────────────\n• Flask App 3.0\n• MobileNetV2 H5\n• Grad-CAM Engine\n• Gunicorn port 5000\n────────────────\nRAM: 4GB · SSD: 50GB"]
    end

    subgraph CLOUD["☁️ Supabase Cloud\n(Singapore Region)"]
        SBAUTH["GoTrue Auth\nJWT tokens"]
        SBDB["PostgreSQL\nprofiles · patients\nexaminations\nRLS Policies"]
        SBST["Storage S3\nxray-images\nheatmap-images"]
        SBRT["Realtime\nWebSocket"]
    end

    APK -->|"HTTPS REST\nport 5000\nPOST /predict"| DOCKER
    APK -->|"Supabase SDK\nHTTPS + WebSocket"| SBAUTH
    APK --> SBDB
    APK --> SBST
    SBRT -->|"WebSocket stream"| APK

    style DEVICE fill:#F0F7FF,stroke:#1565C0
    style VPS    fill:#F0FFFE,stroke:#0D9488
    style CLOUD  fill:#F5F0FF,stroke:#5B21B6
```

---

## Tabel User Flow Lengkap

| No | Aksi Pengguna | Respons Sistem |
|----|---------------|----------------|
| 1 | **Buka Aplikasi** | Splash screen (2 detik) → Cek session Supabase → Jika ada: redirect Dashboard; Jika tidak: redirect Login |
| 2 | **Login** | Isi email & password → `signInWithPassword()` → Simpan session JWT lokal → Redirect Dashboard |
| 3 | **Pilih / Buat Pasien** | Klik Scan Baru → Bottom sheet modal → Pilih pasien (stream real-time) atau buat baru → INSERT ke `patients` PostgreSQL |
| 4 | **Upload Foto X-Ray** | Pilih sumber Galeri / Kamera → Validasi format JPG/PNG & ukuran ≤5MB → Preview gambar tampil |
| 5 | **Tekan 'Analisis AI'** | Loading overlay → POST `/api/predict` (multipart image) ke VPS `43.134.112.117:5000` |
| 6 | **Proses Backend** | Preprocessing (BGR→RGB · resize 224×224 · normalize /255) → Inferensi MobileNetV2 → **Jika confidence ≥ 75%: TB POSITIF; < 75%: NORMAL** → Grad-CAM (GradientTape · JET colormap · alpha blend 0.4) → Return JSON |
| 7 | **Tampil Hasil** | Badge label (🔴 TB POSITIF / 🟢 NORMAL) · Confidence bar · X-Ray + Heatmap berdampingan · Rekomendasi klinis · Disclaimer medis |
| 8 | **Simpan Hasil** | Upload X-Ray → Supabase Storage (`xray-images`) · Upload heatmap → (`heatmap-images`) · INSERT `ExaminationModel` → `examinations` PostgreSQL · Dashboard auto-update via Realtime WebSocket |
| 9 | **Export PDF** _(opsional)_ | Generate PDF (data pasien + hasil + X-Ray + Grad-CAM + rekomendasi + disclaimer) → Android Share Sheet → WhatsApp / Email / Simpan |
| 10 | **Lihat Riwayat** | Tab Riwayat → List pemeriksaan (stream real-time) · Filter: Semua / TB Positif / Normal → Detail scan + gambar dari Supabase Storage |

---

## Pseudocode Grad-CAM

```python
# INPUT  : image_tensor (1, 224, 224, 3)
# OUTPUT : heatmap overlay (JPEG bytes)

# STEP 1 — Preprocessing
img = cv2.imdecode(image_bytes, IMREAD_COLOR)
img = cv2.cvtColor(img, COLOR_BGR2RGB)
img = cv2.resize(img, (224, 224))
img = img.astype(np.float32) / 255.0       # normalize [0, 1]
img_tensor = np.expand_dims(img, axis=0)   # shape: (1, 224, 224, 3)

# STEP 2 — Inference
raw_score  = model.predict(img_tensor)[0][0]
confidence = raw_score * 100               # dalam %

if confidence >= 75.0:                     # threshold = 75%
    label = "TB POSITIF"
    recommendation = "Segera rujuk ke fasilitas kesehatan..."
else:
    label = "NORMAL"
    recommendation = "Tidak terdeteksi indikasi TB..."

# STEP 3 — Grad-CAM Computation
grad_model = Model(inputs=model.input,
                   outputs=[model.get_layer('Conv_1').output, model.output])

with tf.GradientTape() as tape:
    conv_outputs, predictions = grad_model(img_tensor)
    loss = predictions[:, 0]

grads        = tape.gradient(loss, conv_outputs)
pooled_grads = tf.reduce_mean(grads, axis=(0, 1, 2))  # global avg pool

for i in range(pooled_grads.shape[-1]):
    conv_outputs[0, :, :, i] *= pooled_grads[i]

heatmap = tf.reduce_mean(conv_outputs[0], axis=-1)    # (7, 7)
heatmap = tf.nn.relu(heatmap)                          # ReLU
heatmap = (heatmap - heatmap.min()) / (heatmap.max() - heatmap.min())

# STEP 4 — Overlay
heatmap_resized = cv2.resize(heatmap.numpy(), (224, 224))
heatmap_colored = cv2.applyColorMap(
    (heatmap_resized * 255).astype(np.uint8), cv2.COLORMAP_JET
)
overlay = cv2.addWeighted(heatmap_colored, 0.4, original_img, 0.6, 0)

# STEP 5 — Return
_, buffer = cv2.imencode('.jpg', overlay)
return {
    "label":          label,
    "confidence":     round(confidence, 2),
    "heatmap_base64": base64.b64encode(buffer).decode('utf-8'),
    "recommendation": recommendation
}
```

---

*© TBScan Project — Universitas Esa Unggul 2025*
