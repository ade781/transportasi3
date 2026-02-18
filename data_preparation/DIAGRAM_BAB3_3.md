# DIAGRAM ALUR DATA PREPARATION — BAB 3.3
# Pra-Pemrosesan dan Rekayasa Fitur (CRISP-DM)
# ================================================
# File ini berisi diagram Mermaid yang merepresentasikan
# seluruh proses data preparation untuk penelitian segmentasi
# penumpang TransJakarta menggunakan GMM.
# ================================================

## Diagram Mermaid (copy ke https://mermaid.live untuk preview)

```mermaid
flowchart TD
    A([📂 tj180.csv\n189.500 record × 22 kolom]) --> S1

    subgraph S1["STEP 1 — Format & Parse Datetime"]
        direction TB
        S1A["Parsing tapInTime & tapOutTime\n dari string → datetime terstruktur"]
        S1B["+ tapInDate, tapInTime_24h\n+ tapOutDate, tapOutTime_24h\n− tapInTime, tapOutTime"]
        S1A --> S1B
    end

    S1 --> F1([tj180_step1.csv\n189.500 × 24])

    F1 --> S2

    subgraph S2["STEP 2 — Imputasi corridorName"]
        direction TB
        S2A["Missing corridorName: 13.528\n(7,14% dari data)"]
        S2B["Mode per tapInStops\n→ isi 13.464 nilai\nSisa tidak terisi: 64 record"]
        S2A --> S2B
    end

    S2 --> F2([tj180_step2.csv\n189.500 × 24])

    F2 --> S3

    subgraph S3["STEP 3 — Imputasi corridorID"]
        direction TB
        S3A["Missing corridorID: 6.980\n(3,68% dari data)"]
        S3B["Mode per corridorName\n→ isi 6.955 nilai\nSisa tidak terisi: 25 record"]
        S3A --> S3B
    end

    S3 --> F3([tj180_step3.csv\n189.500 × 24])

    F3 --> S4

    subgraph S4["STEP 4 — Drop Transaksi Tidak Lengkap"]
        direction TB
        S4A["Identifikasi baris tanpa tapOutStops\n= transaksi batal / tidak lengkap"]
        S4B["Drop: 12.369 record\nRetensi data: 93,47%"]
        S4A --> S4B
    end

    S4 --> F4([✅ tj180_cleaned.csv\n177.131 × 24])

    F4 --> S5

    subgraph S5["STEP 5 — Rekayasa Fitur Temporal & Durasi"]
        direction TB
        S5A["Ekstrak kategori waktu tap-in:\nhour_category → Pagi/Siang/Sore/Malam"]
        S5B["Hitung durasi perjalanan:\ntrip_duration_min (menit, same-day only)"]
        S5C["Ekstrak hari:\nweekday → Monday–Sunday"]
        S5A --> S5B --> S5C
    end

    S5 --> F5([tj180_cleaned.csv diperbarui\n177.131 × 27])

    F5 --> S6

    subgraph S6["STEP 6 — Feature Selection / Column Dropping"]
        direction TB
        S6A["Drop 18 kolom tidak relevan:\n• PII: transID, payCardID, payCardName, payCardBirthDate\n• Stop codes: tapInStops, tapOutStops\n• Sequence: stopStartSeq, stopEndSeq\n• Koordinat GPS: lat/lon stops\n• Raw datetime: tapInDate, tapInTime_24h, dll\n• Redundan: corridorID, direction, day_type"]
        S6B["Tersisa 9 kolom untuk modeling"]
        S6A --> S6B
    end

    S6 --> F6([tj180_dropped.csv\n177.131 × 9])

    F6 --> S7

    subgraph S7["STEP 7 — Feature Encoding"]
        direction TB
        S7A["Binary Encoding:\npayCardSex → M=0, F=1"]
        S7B["Ordinal Encoding:\nhour_category → Pagi=1, Siang=2, Sore=3, Malam=4\nweekday → Monday=1 … Sunday=7"]
        S7C["Label Encoding \\(urutan alfabet\\):\ncorridorName → 216 kategori\npayCardBank → 6 kategori\ntapInStopsName → 5.221 kategori\ntapOutStopsName → 4.481 kategori"]
        S7D["Kolom numerik tidak diubah:\npayAmount, trip_duration_min"]
        S7A --> S7B --> S7C --> S7D
    end

    S7 --> F7([tj180_encoded.csv\n177.131 × 9])

    F7 --> S8

    subgraph S8["STEP 8 — Outlier Handling"]
        direction TB
        S8A["Imputasi NA tersisa → mode per kolom"]
        S8B["trip_duration_min: IQR Capping\nQ1−1.5×IQR s/d Q3+1.5×IQR\n→ range: 21–119 menit"]
        S8C["payAmount: IQR check\n→ tidak ada perubahan"]
        S8A --> S8B --> S8C
    end

    S8 --> F8([tj180_no_outlier.csv\n177.131 × 9])

    F8 --> S9

    subgraph S9["STEP 9 — Feature Scaling"]
        direction TB
        S9A["Min-Max Normalization\nx_scaled = (x − min) / (max − min)"]
        S9B["Semua 9 fitur → rentang \\[0, 1\\]"]
        S9A --> S9B
    end

    S9 --> F9([tj180_scaled.csv\n177.131 × 9])

    F9 --> S10

    subgraph S10["STEP 10 — Save Artifacts"]
        direction TB
        S10A["encoding_maps.rds\n(peta encoding tiap kolom kategorikal)"]
        S10B["scaling_params.rds\n(min/max per fitur)"]
        S10C["pipeline_metadata.rds / .txt\n(log eksekusi pipeline)"]
        S10A --> S10B --> S10C
    end

    S10 --> FINAL

    FINAL(["🎯 tj180_final.csv\n177.131 record × 9 fitur\nSemua numerik, scaled \\[0,1\\]\nSiap untuk GMM Clustering"])

    style A fill:#e8f4f8,stroke:#2196F3
    style FINAL fill:#e8f5e9,stroke:#4CAF50,stroke-width:2px
    style F4 fill:#fff3e0,stroke:#FF9800
    style S6 fill:#fce4ec,stroke:#E91E63
    style S7 fill:#f3e5f5,stroke:#9C27B0
    style S9 fill:#e8eaf6,stroke:#3F51B5
```

---

## 9 FITUR FINAL (input GMM)

| # | Fitur | Tipe Asli | Encoding | Rentang | Kategori |
|---|-------|-----------|----------|---------|----------|
| 1 | `corridorName_encoded` | Kategorikal (216 nilai) | Label (alfabet) | [0, 1] | Rute |
| 2 | `tapInStopsName_encoded` | Kategorikal (5.221 nilai) | Label (alfabet) | [0, 1] | Rute |
| 3 | `tapOutStopsName_encoded` | Kategorikal (4.481 nilai) | Label (alfabet) | [0, 1] | Rute |
| 4 | `payCardBank_encoded` | Kategorikal (6 nilai) | Label (alfabet) | [0, 1] | Pembayaran |
| 5 | `payCardSex_encoded` | Kategorikal (M/F) | Binary: M=0, F=1 | [0, 1] | Pembayaran |
| 6 | `payAmount` | Numerik (kontinu) | Min-Max saja | [0, 1] | Pembayaran |
| 7 | `hour_category_encoded` | Ordinal (4 kategori) | Ordinal: 1–4 | [0, 1] | Temporal |
| 8 | `weekday_encoded` | Ordinal (7 hari) | Ordinal: 1–7 | [0, 1] | Temporal |
| 9 | `trip_duration_min` | Numerik, kontinu (menit) | IQR cap + Min-Max | [0, 1] | Perjalanan |

**Kolom yang dieliminasi dari versi sebelumnya:**
- `corridorID` → redundan dengan `corridorName`
- `direction` → nilai 0/1 ambigu, tidak konsisten lintas koridor
- `day_type` → turunan langsung dari `weekday` (linear dependency)

---

## RINGKASAN TRANSFORMASI DATA

| Tahap | Records | Kolom |
|-------|---------|-------|
| Raw input | 189.500 | 22 |
| Step 1 (datetime) | 189.500 | 24 |
| Step 4 (drop incomplete) | **177.131** | 24 |
| Step 5 (temporal features) | 177.131 | 27 |
| Step 6 (feature selection) | 177.131 | **9** |
| Step 7–9 (encode + scale) | 177.131 | 9 |
| **Output Final** | **177.131** | **9** |

Retensi data: **93,47%**
