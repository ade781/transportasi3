# DATA PREPARATION - TRANSPORTASI

Pipeline untuk membersihkan dan mempersiapkan data transportasi publik Jakarta.

## 📁 Struktur File

```
data_preparation/
├── run_all.r                           # Master script - jalankan ini untuk semua step
├── step_1_format_datetime.r            # 📅 Parse & format tanggal/waktu
├── step_2_impute_corridorname.r        # 🔧 Impute missing corridorName
├── step_3_impute_corridorid.r          # 🔧 Impute missing corridorID
├── step_4_drop_incomplete_transactions.r # ✂️ Drop incomplete transactions
├── step_5_hour_categorization.r        # ⏰ Buat temporal features
├── step_6_feature_dropping.r           # 🗑️  Drop kolom tidak perlu
├── step_7_feature_encoding.r           # 🔢 Encode categorical → numeric
├── check_missing_values.r              # 🔍 Utility check missing values
└── README.md                           # 📖 Dokumentasi (file ini)
```

## 🚀 Cara Menjalankan

### Opsi 1: Jalankan Semua Step (Recommended)
```r
# Dari folder root (transportasi3/)
source("data_preparation/run_all.r")
```

### Opsi 2: Jalankan Step Individual (untuk debug)
```r
# Pastikan berada di folder root
setwd("c:/Users/ad/OneDrive/Dokumen/ad/COBA/transportasi3")

# Jalankan step by step
source("data_preparation/step_1_format_datetime.r")
source("data_preparation/step_2_impute_corridorname.r")
source("data_preparation/step_3_impute_corridorid.r")
source("data_preparation/step_4_drop_incomplete_transactions.r")
source("data_preparation/step_5_hour_categorization.r")
source("data_preparation/step_6_feature_dropping.r")
source("data_preparation/step_7_feature_encoding.r")
```

### Opsi 3: Check Missing Values (tanpa melanjutkan)
```r
# Hanya untuk analisis missing values, tidak modifikasi data
source("data_preparation/check_missing_values.r")
```

## 📊 Detail Setiap Step

### Step 1: Format Datetime
**Input:** `tj180.csv`  
**Output:** `tj180_step1.csv`

**Proses:**
- Parse kolom `tapInTime` dan `tapOutTime` (format: "m/d/Y H:M")
- Pisahkan menjadi 2 kolom: Date dan Time
- Konversi waktu ke format 24 jam
- Hapus kolom original

**Kolom baru:**
- `tapInDate` - Tanggal tap-in (Date)
- `tapInTime_24h` - Waktu tap-in format 24-jam (HH:MM:SS)
- `tapOutDate` - Tanggal tap-out (Date)
- `tapOutTime_24h` - Waktu tap-out format 24-jam (HH:MM:SS)

**Kolom dihapus:**
- `tapInTime`, `tapOutTime`

---

### Step 2: Impute corridorName
**Input:** `tj180_step1.csv`  
**Output:** `tj180_step2.csv`

**Metode:** Lookup/Join-based Imputation  
**Strategi:** Mode-based (nilai paling sering muncul)

**Proses:**
- Identifikasi missing values pada `corridorName`
- Group by `tapInStops`
- Ambil `corridorName` yang paling sering muncul per group
- Fill missing values dengan mapping tersebut

**Hasil:**
- ~13,500 missing values terisi
- Success rate: ~99.5%

---

### Step 3: Impute corridorID
**Input:** `tj180_step2.csv`  
**Output:** `tj180_cleaned.csv` ✅ (Final output)

**Metode:** Lookup/Join-based Imputation  
**Strategi:** Mode-based (nilai paling sering muncul)

**Proses:**
- Identifikasi missing values pada `corridorID`
- Group by `corridorName`
- Ambil `corridorID` yang paling sering muncul per group
- Fill missing values dengan mapping tersebut

**Hasil:**
- ~7,000 missing values terisi
- Success rate: ~99.6%

---

### Step 4: Drop Incomplete Transactions
**Input:** `tj180_step3.csv`  
**Output:** `tj180_step4.csv`

**Metode:** Filtering/Dropping rows

**Proses:**
- Identifikasi incomplete transactions (missing tapOutStops)
- Verifikasi pattern: jika tapOutStops kosong → seluruh tapOut columns kosong
- Drop dengan semua rows yang punya missing tapOutStops

**Rationale:**
- Structural missing: tidak ada random missing, tapi complete absence dari tap-out record
- Jika tapOut kosong, data incomplete dan tidak bisa dianalisis untuk full customer journey
- Hanya keep complete transactions untuk analisis yang meaningful

**Hasil:**
- Incomplete transactions identified: 12,369 (6.53%)
- Incomplete transactions dropped: 12,369
- Final retained records: 177,131 (93.47% retention rate)

---

### Step 5: Hour Categorization & Temporal Features
**Input:** `tj180_step4.csv`  
**Output:** `tj180_step5.csv` (lebih dikenal sebagai `tj180_cleaned.csv`)

**Proses:**
- Kategorisasi jam menjadi 4 periode: Pagi (05-09), Siang (09-14), Sore (14-18), Malam (18-22)
- Ekstraksi hari dalam minggu (Monday-Sunday) dari tapInDate
- Klasifikasi tipe hari: Weekday atau Weekend
- Hitung trip duration dalam menit dengan validasi: hanya jika same day

**Kolom baru:**
- `hour_category` - Kategori waktu (Pagi/Siang/Sore/Malam) - text
- `weekday` - Hari dalam seminggu (Monday-Sunday) - text
- `day_type` - Jenis hari (Weekday/Weekend) - text
- `trip_duration_min` - Durasi perjalanan dalam menit - numeric

**Hasil:**
- 4 periode waktu yang balanced
- Distribution weekday/weekend sesuai kalender
- Trip duration valid hanya untuk same-day trips

---

### Step 6: Feature Dropping 🗑️
**Input:** `tj180_cleaned.csv` (dari Step 5)  
**Output:** `tj180_dropped.csv`

**Tujuan:**
- Identifikasi dan DROP kolom yang tidak perlu untuk modeling
- Fokus pada kolom relevan untuk GMM passenger segmentation
- Mengurangi dimensionalitas data

**Kolom yang DIKEEP (13 kolom):**
- **Route**: `corridorID`, `corridorName`, `direction`, `tapInStopsName`, `tapOutStopsName`
- **Payment**: `payCardBank`, `payCardSex`, `payAmount`
- **Temporal**: `hour_category`, `weekday`, `day_type`
- **Journey**: `trip_duration_min`

**Kolom yang DIDROP:**
- Identifiers: `transID`, `payCardID`, `payCardName` (PII, terlalu unique)
- Raw datetime: `tapInDate`, `tapInTime_24h`, `tapOutDate`, `tapOutTime_24h` (sudah extract)
- Stop codes: `tapInStops`, `tapOutStops` (gunakan names saja)
- Sequences: `stopStartSeq`, `stopEndSeq` (tidak perlu)
- Coordinates: semua `*Lat`, `*Lon` (optional)
- Personal: `payCardBirthDate` (sparse)

**Hasil:**
- Original 26 columns → Dropped 13 columns → Keep 13 columns
- Data tetap 177,131 rows
- Focus: behavioral dan route features

---

### Step 7: Feature Encoding 🔢
**Input:** `tj180_dropped.csv` (dari Step 6)  
**Output:** `tj180_encoded.csv` ✅ **FINAL - READY FOR MODELING**

**Tujuan:**
- Convert semua categorical columns ke numeric
- Siap untuk algorithms ML (GMM, clustering, dll)
- Ensure konsistensi encoding

**Encoding Methods:**

| Kolom | Tipe | Mapping |
|-------|------|---------|
| `payCardSex` | Binary | M=0, F=1 |
| `day_type` | Binary | Weekday=0, Weekend=1 |
| `hour_category` | Ordinal | Pagi=1, Siang=2, Sore=3, Malam=4 |
| `weekday` | Ordinal | Monday=1, ..., Sunday=7 |
| `payCardBank` | Label | 1, 2, 3, ... (alphabetical) |
| `corridorName` | Label | 1, 2, 3, ... (alphabetical) |
| `direction` | Label | Numeric (0 atau 1) |
| `tapInStopsName` | Label | 1, 2, 3, ... |
| `tapOutStopsName` | Label | 1, 2, 3, ... |

**Output Format:**
- Total 13 columns (semua numeric)
- Ready untuk GMM dan clustering algorithms
- No missing values
- Fully encoded

---

## 📈 Summary Pipeline

| Metrik | Value |
|--------|-------|
| **Raw Data Records** | 189,500 |
| **Final Encoded Records** | 177,131 |
| **Records Dropped** | 12,369 (6.53%) |
| **Data Retention** | 93.47% |
| **Kolom Original** | 22 |
| **Kolom Step 5** | 26 |
| **Kolom Step 6** | 13 (selected) |
| **Kolom Step 7 (Final)** | 13 (encoded) |
| **Waktu Eksekusi** | ~30 detik (all 7 steps) |
| **Categorical Variables Encoded** | 9 |

### Breakdown by Step

| Step | Input | Output | Action |
|------|-------|--------|--------|
| 1 | 189,500 recs | 189,500 | Parse datetime |
| 2 | 189,500 | 189,500 | Impute corridorName |
| 3 | 189,500 | 189,500 | Impute corridorID |
| 4 | 189,500 | 177,131 | Drop incomplete |
| 5 | 177,131 | 177,131 | Add temporal features |
| 6 | 177,131 (26 cols) | 177,131 (13 cols) | Drop unnecessary |
| 7 | 177,131 (13 cols) | **177,131 (13 numeric)** | **Encode categorical** |

## 📦 Dependencies

```r
library(dplyr)
library(lubridate)
library(readr)
```

## ✅ Final Output

**Primary Output:** `tj180_encoded.csv` ⭐ **READY FOR MODELING**  
**Intermediate:** `tj180_dropped.csv` (dari Step 6, untuk reference)  
**Previous:** `tj180_cleaned.csv` (dari Step 5)  

**📊 Final Dataset Characteristics:**
- Records: 177,131 (93.47% dari raw data)
- Columns: **13 numeric features** (fully encoded)
- Status: Ready untuk GMM, clustering, dan modeling

**13 Features Dalam Output:**

| # | Feature | Type | Values/Range |
|---|---------|------|--------------|
| 1 | corridorID | Integer | 1-30+ |
| 2 | corridorName_encoded | Integer | 1-30+ |
| 3 | direction_encoded | Integer | 0-1 |
| 4 | tapInStopsName_encoded | Integer | 1-200+ |
| 5 | tapOutStopsName_encoded | Integer | 1-200+ |
| 6 | payCardBank_encoded | Integer | 1-10 |
| 7 | payCardSex_encoded | Binary | 0-1 |
| 8 | payAmount | Integer | Rupiah amount |
| 9 | hour_category_encoded | Ordinal | 1-4 |
| 10 | weekday_encoded | Ordinal | 1-7 |
| 11 | day_type_encoded | Binary | 0-1 |
| 12 | trip_duration_min | Float | Minutes |

**Data Quality Metrics:**
- ✅ Complete transactions (100% tap-in + tap-out)
- ✅ Missing values fixed: corridorName 99.5%, corridorID 99.6%
- ✅ All categorical → numeric encoding
- ✅ Temporal features extracted
- ✅ No identifier columns (privacy safe)
- ✅ Dimensionality optimized (13 features)
- ✅ Zero missing values in final output

**Ready For:**
- ✅ GMM passenger segmentation
- ✅ Clustering algorithms
- ✅ Behavioral analysis
- ✅ Any ML model requiring numeric input

---

**Dibuat oleh:** Data Preparation Pipeline  
**Terakhir diupdate:** 2026-02-19  
**Version:** 7 Steps (Clean → Feature → Drop → Encode)
