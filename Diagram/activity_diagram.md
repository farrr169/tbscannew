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