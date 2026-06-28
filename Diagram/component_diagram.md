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