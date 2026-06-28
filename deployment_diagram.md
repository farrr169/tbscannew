```mermaid
graph LR
    subgraph DEVICE["📱 Android Device"]
        APK["TBScan.apk ~38MB\n────────────────\n• Flutter Engine\n• Supabase Flutter SDK\n• TFLite Runtime\n• tb_model_int8.tflite\n• HTTP Client Dio\n────────────────\nAndroid 7.0+ (API 24+)"]
    end

    subgraph VPS["🖥️ VPS Ubuntu 24.04"]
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