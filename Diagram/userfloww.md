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