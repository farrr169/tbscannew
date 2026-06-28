# Use Case Diagram — Sistem TBSCAN

```mermaid
flowchart LR

    %% =====================================
    %% AKTOR
    %% =====================================
    subgraph ACTOR[" "]
    direction TB

        TM[Tenaga Medis]
        ADM[Admin]

    end

    %% =====================================
    %% SYSTEM BOUNDARY
    %% =====================================
    subgraph SISTEM["SISTEM TBSCAN"]
    direction TB

        UC01(("UC-01<br>Login & Logout"))
        UC02(("UC-01<br>Manajemen Data Pasien"))
        UC03(("UC-02<br>Upload Citra X-Ray"))
        UC04(("UC-03<br>Analisis AI & Prediksi TB"))
        UC05(("UC-04<br>Visualisasi Grad-CAM"))
        UC06(("UC-05<br>Lihat Hasil Pemeriksaan"))
        UC07(("UC-07<br>Lihat Riwayat Pemeriksaan"))
        UC08(("UC-08<br>Ekspor Laporan PDF"))
        UC09(("UC-09<br>Informasi Edukasi TB"))

        UC10(("UC-10<br>Kelola Akun Pengguna"))
        UC11(("UC-11<br>Lihat Statistik Global"))
        UC12(("UC-12<br>Kelola Master Data Sistem"))

    end

    %% =====================================
    %% RELASI TENAGA MEDIS
    %% =====================================
    TM --- UC01
    TM --- UC02
    TM --- UC03
    TM --- UC04
    TM --- UC06
    TM --- UC07
    TM --- UC09

    %% =====================================
    %% RELASI ADMIN
    %% =====================================
    ADM --- UC10
    ADM --- UC11
    ADM --- UC12

    %% =====================================
    %% INCLUDE & EXTEND
    %% =====================================
    UC04 -. «include» .-> UC05
    UC04 -. «include» .-> UC03
    UC06 -. «extend» .-> UC08
    UC07 -. «include» .-> UC01

    %% =====================================
    %% STYLE SYSTEM
    %% =====================================
    style SISTEM fill:#F8F8F8,stroke:#777,stroke-width:2px
    style ACTOR fill:transparent,stroke:transparent

    %% =====================================
    %% STYLE USE CASE
    %% =====================================
    style UC01 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC02 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC03 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC04 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC05 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC06 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC07 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC08 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC09 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC10 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC11 fill:#F4E7BE,stroke:#B59B4A,color:#000
    style UC12 fill:#F4E7BE,stroke:#B59B4A,color:#000

    %% =====================================
    %% STYLE AKTOR
    %% =====================================
    style TM fill:#FFFFFF,stroke:#666,color:#000
    style ADM fill:#FFFFFF,stroke:#666,color:#000
```