# Data Preparation Pipeline v3.0  
## Bab 3 — Metodologi & Persiapan Data

Pipeline pra-pemrosesan untuk segmentasi pola perjalanan penumpang TransJakarta menggunakan **Gaussian Mixture Model (GMM)** dengan pendekatan **temporal feature yang disederhanakan dan rasional**.

---

## 1. Introduksi Metodologi

Penelitian ini menganalisis pola perjalanan penumpang TransJakarta berdasarkan **tiga fitur temporal inti** yang relevan secara operasional:

- **Waktu Keberangkatan** (`tapIn_hour`) — jam masuk desimal (05:00–22:00)
- **Waktu Kedatangan** (`tapOut_hour`) — jam keluar desimal (05:00–22:00)  
- **Durasi Perjalanan** (`duration_minutes`) — waktu di bus (0–180 menit)

Pendekatan ini **menghilangkan kompleksitas berlebihan** (sin/cos encoding, frequency table, kategorikal ordinal) dan fokus pada **aspek temporal yang sesuai konteks operasional TransJakarta** (jam kerja 05:00–22:00, bukan siklikal 24 jam).

---

## 2. Pipeline Alur Metodologi

### 2.1 Diagram Alur Data

```
┌─────────────────────────────────────────────────────────────────┐
│                    RAW DATA (tj180.csv)                         │
│               189,500 records × 22 columns                      │
│  ├─ tapInTime, tapOutTime (format: "4/3/2023 6:53")            │
│  ├─ corridorID, corridorName (lokasi halte)                    │
│  ├─ payCardBank, payCardSex (demografi user)                   │
│  └─ ... (lainnya: payAmount, customerID, etc.)                 │
└────────────────────┬────────────────────────────────────────────┘
                     │
        ┌────────────▼─────────────┐
        │  STEP 1: Format Datetime  │
        │  (Parse time strings)     │
        ├───────────────────────────┤
        │ Output: step1.csv         │
        │ 189,500 rows × 24 cols    │
        └────────────────┬──────────┘
                         │
        ┌────────────────▼─────────────┐
        │  STEP 2: Impute Missing      │
        │  (Mode per category)         │
        ├───────────────────────────────┤
        │ Output: step2.csv            │
        │ 189,500 rows (filled 13.4K)  │
        └────────────────┬──────────────┘
                         │
        ┌────────────────▼─────────────────────┐
        │  STEP 3: Drop Incomplete             │
        │  (Remove: no tapOut stops)           │
        ├──────────────────────────────────────┤
        │ Output: step3.csv + tj180_cleaned.csv│
        │ 177,131 rows (93.5% retained)        │
        │ ★ CHECKPOINT untuk downstream       │
        └────────────────┬─────────────────────┘
                         │
        ┌────────────────▼──────────────────┐
        │  STEP 4: Feature Selection       │
        │  (Keep only temporal + identifier)│
        ├───────────────────────────────────┤
        │ Output: step4.csv                │
        │ Kolom: transID, payCardID,       │
        │        tapInTime_24h, tapOutTime │
        │ 177,131 rows × 7 cols            │
        └────────────────┬──────────────────┘
                         │
        ┌────────────────▼──────────────────┐
        │  STEP 5: Time Transform          │
        │  (hms → decimal hour)            │
        │  Filter: 05:00–22:00 only        │
        ├───────────────────────────────────┤
        │ Output: step5.csv                │
        │ tapIn_hour, tapOut_hour (desimal)│
        │ 162,720 rows (91.9% retained)    │
        │ ✓ Outside operating hours removed│
        └────────────────┬──────────────────┘
                         │
        ┌────────────────▼──────────────────┐
        │  STEP 6: Duration Calculation    │
        │  & Validation                    │
        ├───────────────────────────────────┤
        │ Output: step6.csv                │
        │ duration_min = (out − in) × 60   │
        │ 162,719 rows (99.9% retained)    │
        │ ✓ Duration ≤ 0 & > 180 removed   │
        │ Mean: 70.58 min, SD: 28.18 min  │
        └────────────────┬──────────────────┘
                         │
        ┌────────────────▼──────────────────────┐
        │  STEP 7: Z-Score Normalization      │
        │  & Save Final Dataset               │
        ├──────────────────────────────────────┤
        │ Output: step7.csv + tj180_final.csv  │
        │ All features: z = (x − μ) / σ       │
        │ Result: mean=0, sd=1 all features   │
        │ 162,719 rows × 3 features           │
        │ ★★ INPUT UTAMA untuk GMM           │
        └──────────────┬───────────────────────┘
                       │
         ┌─────────────▼──────────────────┐
         │   FINAL DATASET (GMM-ready)   │
         │  162,719 trips × 3 features   │
         │  (Z-scored, normalized)       │
         └───────────────────────────────┘
```

### 2.2 Diagram Transformasi Fitur

```
                FITUR ASLI          OPERASI            FITUR AKHIR
                ──────────────────────────────────────────────────

tapInTime_24h   08:30:00  ──┐                    
                            ├─ hms → numeric  ──→ tapIn_hour (8.5)
                            │   divide / 3600      │
                            │                      ├─ Z-score
                            │    Filter 05-22  ──→ tapIn_hour_z
                            │                      
                            
tapOutTime_24h  09:40:00  ──┼─ hms → numeric  ──→ tapOut_hour (9.67)
                            │   divide / 3600      │
                            │                      ├─ Z-score
                            │    Filter 05-22  ──→ tapOut_hour_z
                            │

tapIn_hour      8.5  ┐                               
                     ├─ (tapOut − tapIn) × 60
tapOut_hour     9.67 ┘                          ──→ duration_min (70.2)
                                                     │
                    Filter: 0 < dur ≤ 180  ────┤    ├─ Z-score
                                                     ├─ Remove outliers
                                                     │
                                            ──→ duration_min_z
```

---

## 3. Fitur Final (3 Kolom untuk GMM)

| # | Nama Fitur | Tipe | Jangkauan (Raw) | Jangkauan (Z-scored) | Deskripsi |
|---|---|---|---|---|---|
| 1 | `tapIn_hour` | Desimal | 5.00–21.68 | -1.347–1.745 | Jam keberangkatan (05:00–22:00, bukan siklikal) |
| 2 | `tapOut_hour` | Desimal | 5.33–22.00 | -1.446–1.525 | Jam kedatangan (05:00–22:00, bukan siklikal) |
| 3 | `duration_minutes` | Desimal | 15–180 | -1.972–3.883 | Durasi perjalanan di bus (menit, outliers removed) |

**Catatan:** Ketiga fitur merupakan representasi **linear** jangka waktu operasional TransJakarta (05:00–22:00), bukan siklikal. Tidak menggunakan sin/cos encoding karena discontinuity malam hari (22:00→05:00) tidak relevan dalam konteks analisis ini.

---

## 4. Deskripsi Langkah-Langkah (Steps 1–7)

### Step 1: Format Datetime
- **Input:** Kolom `tapInTime`, `tapOutTime` dalam format string "4/3/2023 6:53"
- **Output:** Kolom `tapInDate`, `tapInTime_24h`, `tapOutDate`, `tapOutTime_24h` (Date + hms objects)
- **Operasi:** Parsing dengan `lubridate` library

### Step 2: Impute Missing Values
- **Input:** 189,500 records dengan missing values di corridorName, corridorID
- **Output:** Same count, filled dengan mode per kategori (median imputation untuk nominal)
- **Operasi:** Mode imputation strategis untuk menjaga relasi logical antar field

### Step 3: Drop Incomplete Transactions
- **Input:** 189,500 cleaned records
- **Output:** 177,131 records (12,369 dropped = 6.5%)
- **Kriteria drop:** Transaksi tanpa informasi `tapOutStops` (tidak selesai tap-out)
- **Artifact:** Checkpoint `tj180_cleaned.csv` disimpan untuk auditability

### Step 4: Feature Selection
- **Input:** 177,131 records × 24 kolom (hasil Step 3)
- **Output:** 177,131 records × 7 kolom (hanya temporal + identifier kecil)
- **Kolom dikeep:** `transID`, `payCardID`, `corridorID`, `tapInDate`, `tapOutDate`, `tapInTime_24h`, `tapOutTime_24h`
- **Alasan:** GMM adalah model unsupervised berbasis fitur kontinu numerik; metadata dan categorical tidak berkontribusi pada clustering temporal

### Step 5: Time Transform (Decimal Hour Conversion)
- **Input:** 177,131 records with `tapInTime_24h`, `tapOutTime_24h` (hms class)
- **Output:** 162,720 records × 7 kolom (operasional hours only)
- **Konversi:** 
  - `tapIn_hour = as.numeric(tapInTime_24h) / 3600` 
  - `tapOut_hour = as.numeric(tapOutTime_24h) / 3600`
- **Filter:** Hanya transaksi dalam jam operasional TransJakarta (05:00–22:00)
  - Dropped: 14,411 rows (8.1%) di luar jam operasional
- **Justifikasi:** TransJakarta hanya beroperasi 05:00–22:00; representasi linear cukup, tidak perlu cyclic encoding

### Step 6: Duration Calculation & Outlier Removal
- **Input:** 162,720 records
- **Output:** 162,719 records (1 row outlier dropped)
- **Kalkulasi:** `duration_minutes = (tapOut_hour − tapIn_hour) × 60`
- **Validasi & pembersihan:**
  - Drop `duration ≤ 0` (tap-out sebelum tap-in → data error)
  - Drop `duration > 180` (>3 jam → kemungkinan lupa tap-out)
  - Dropped: 1 outlier total
- **Distribusi akhir:** mean=70.58 min, median=69 min, sd=28.18 min

### Step 7: Z-Score Normalization & Save
- **Input:** 162,719 records × 7 kolom
- **Output:** 162,719 records × 3 kolom (final GMM input)
- **Fitur:** Hanya ketiga fitur numerik ternormalisasi
- **Normalisasi:** Z-score untuk setiap fitur
  - Formula: $z_i = \frac{x_i - \mu}{\sigma}$
  - Hasil: mean=0, sd=1 untuk semua 3 fitur
- **Justifikasi Z-score (bukan Min-Max):**
  - GMM optimal dengan fitur terdistribusi normal dan zscore-normalized
  - Parameter initialization lebih stabil pada nilai mean-centered
- **Artifacts saved:**
  - `csv_outputs/step7.csv` — dataset final untuk downstream
  - `tj180_final.csv` — copy di root level (GMM input utama)
  - `artifacts/scaling_params.rds` — μ, σ per fitur (untuk inverse transform)
  - `artifacts/pipeline_metadata.txt` — dokumentasi pipeline

---

## 5. Data Quality & Retention Metrics

| Tahap | Rows | Persen | Alasan Drop |
|---|---|---|---|
| **Raw (tj180.csv)** | 189,500 | 100.0% | — |
| **After Step 2 (Impute)** | 189,500 | 100.0% | Filled, no drop |
| **After Step 3 (Incomplete)** | 177,131 | 93.5% | No tapOutStops (12,369) |
| **After Step 5 (Op. Hours)** | 162,720 | 85.9%* | Outside 05:00–22:00 (14,411) |
| **After Step 6 (Duration)** | 162,719 | 85.9% | dur>180 & dur≤0 (1) |
| **Final (Step 7, Z-scored)** | **162,719** | **85.9%** | ✓ Ready for GMM |

*Persentase dihitung dari raw (189,500).

---

## 6. Struktur File Output

```
data_preparation/
├── csv_outputs/
│   ├── step1.csv         ← 189,500 rows × 24 cols (formatted datetime)
│   ├── step2.csv         ← 189,500 rows (imputed missing)
│   ├── step3.csv         ← 177,131 rows (incomplete dropped)
│   ├── step4.csv         ← 177,131 rows × 7 cols (feature selected)
│   ├── step5.csv         ← 162,720 rows × 7 cols (decimal hour)
│   ├── step6.csv         ← 162,719 rows × 7 cols (duration + validation)
│   └── step7.csv         ← 162,719 rows × 3 cols (Z-normalized final)
│
├── artifacts/
│   ├── scaling_params.rds       ← μ,σ per feature (R object)
│   ├── pipeline_metadata.txt    ← Human-readable metadata
│   └── pipeline_metadata.rds    ← Full metadata (R object)
│
├── step_1_format_datetime.r     ← R script
├── step_2_impute_missing.r
├── step_3_drop_incomplete.r
├── step_4_feature_selection.r
├── step_5_time_transform.r
├── step_6_duration.r
├── step_7_normalize.r
└── run_all.r                    ← Master orchestrator
```

---

## 7. Eksekusi Pipeline

### Quick Run

```r
# Dari project root (transportasi3/)
Rscript data_preparation/run_all.r
```

### Output

```
########################################################################
#  PIPELINE COMPLETED SUCCESSFULLY
#  Total time: 14.4 seconds
#  Final dataset: 162,719 records × 3 features
#  Features: tapIn_hour, tapOut_hour, duration_minutes
#
#  Files:
#    data_preparation/csv_outputs/   — semua CSV intermediate
#    tj180_final.csv                 — GMM input (Z-scored)
#    tj180_cleaned.csv               — Checkpoint Step 3
#    artifacts/scaling_params.rds    — Z-score parameters
#    artifacts/pipeline_metadata.txt — Pipeline metadata
########################################################################
```

---

## 8. Justifikasi Desain Metodologi

### Mengapa Pendekatan Temporal Sederhana?

1. **Relevansi Kontekstual**
   - TransJakarta beroperasi 05:00–22:00, bukan 24 jam
   - Tidak ada layanan di luar jam ini → discontinuity malam tidak relevan
   - Representasi linear jam desimal cukup menangkap pola perjalanan

2. **Menghindari Overfitting**
   - Pipeline sebelumnya (v2.0) menggunakan 11 fitur: sin/cos jam, sin/cos hari, frequency tables, ordinal fare, binary gender
   - Dengan 162,719 samples & 11 fitur → kompleksitas tinggi, risiko overfitting
   - Metodologi v3.0: 3 fitur **temporal murni** → fokus pada pola *kapan* penumpang bepergian

3. **Interpretabilitas GMM**
   - Cluster dengan 3 fitur mudah diinterpretasi: "commute pagi", "arus tenggat", "perjalanan panjang"
   - Cluster dengan 11 fitur mixed (sin/cos + frequency + ordinal) → hasil akan sulit dikomunikasikan ke stakeholder

4. **Konsistensi dengan TransJakarta Operations**
   - Perusahaan memikirkan pola dalam domain: "berapa banyak perjalanan jam 7-8?", "durasi rata-rata rute X?"
   - Bukan domain sin/cos atau frequency normalization

### Mengapa Z-Score (bukan Min-Max)?

- **GMM assumption:** Fitur terdistribusi Gaussian dengan covariance matrix
- **Z-score properties:** Mean-centered (μ=0), unit variance (σ=1) → optimal fitting untuk mixture model
- **Min-Max properties:** Bounded [0,1] → bias covariance, suboptimal EM convergence

### Mengapa Drop Durasi > 180 Menit?

- **Context:** TransJakarta rute terjauh (Kota–Bandara) ≈ 90 menit
- **Durasi > 180 menit:** Anomali data (lupa tap-out) atau error sistem
- **Retention:** Hanya 1 record dropped (99.9% retained) → minimal information loss

---

## 9. Catatan untuk Thesis

**Bagian ini sesuai untuk BAB III (Metodologi & Analisis Data) thesis:**

- Section 1–2: Pengantar metodologi & diagram alur (untuk framework chapter)
- Section 3: Tabel fitur final & spesifikasi (untuk data specification)
- Section 4: Deskripsi langkah-langkah (untuk procedural methodology)
- Section 5–6: Data quality & retention metrics (untuk quality assurance section)
- Section 8: Justifikasi desain (untuk rationale / limitations chapter)

---

**Version:** 3.0  
**Last Updated:** February 2026  
**Status:** Production-ready for GMM clustering
