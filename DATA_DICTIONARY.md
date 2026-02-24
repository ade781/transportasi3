# Data Dictionary — tj180_final.csv

## 📋 Overview

**File**: `tj180_final.csv`  
**Jenis**: Prepared & Normalized Dataset  
**Total Baris**: 168,134 observations (bukan termasuk header)  
**Total Kolom**: 6 features  
**Status**: Ready untuk GMM clustering dan Association Rule Mining  

---

## 📊 Detail Kolom

### 1. **z_tapIn_hour** (Float)
- **Deskripsi**: Jam tap-in yang sudah di-normalize menggunakan Z-score
- **Rentang Asli**: 05:00 - 22:00 (jam operasi TransJakarta)
- **Transformasi**: Z-score normalisasi `(x - mean) / std_dev`
- **Kegunaan**: Feature untuk GMM clustering (identifikasi pola waktu perjalanan)
- **Satuan**: Standar deviasi dari rata-rata jam tap-in

**Contoh**:
```
0.7526   = 0.75 deviasi standar di atas rata-rata
-1.2439  = 1.24 deviasi standar di bawah rata-rata
```

---

### 2. **z_duration_minutes** (Float)
- **Deskripsi**: Durasi perjalanan (menit) yang sudah di-normalize
- **Rentang Asli**: 1 - 180 menit (sudah difilter di STEP 02)
- **Transformasi**: Z-score normalisasi `(x - mean) / std_dev`
- **Kegunaan**: Feature untuk GMM (identifikasi durasi perjalanan panjang/pendek)
- **Satuan**: Standar deviasi dari rata-rata durasi

**Contoh**:
```
0.3210   = perjalanan lebih lama dari rata-rata
-0.3195  = perjalanan lebih pendek dari rata-rata
```

---

### 3. **z_n_trips** (Float)
- **Deskripsi**: Jumlah trips per hari yang sudah di-normalize
- **Rentang Asli**: Minimal 1 trip, Maksimal 6 trips per hari (sudah difilter di STEP 06)
- **Transformasi**: Z-score normalisasi
- **Kegunaan**: Feature untuk GMM (identifikasi pola daily commuting)
- **Satuan**: Standar deviasi dari rata-rata jumlah trips

**Interpretasi**:
```
Positif  = pengguna dengan trips lebih banyak dari biasanya
Negatif  = pengguna dengan trips lebih sedikit dari biasanya
```

---

### 4. **z_n_days_month** (Float)
- **Deskripsi**: Jumlah hari aktif dalam sebulan yang sudah di-normalize
- **Rentang Asli**: Days per month dalam dataset
- **Transformasi**: Z-score normalisasi
- **Kegunaan**: Feature untuk GMM (identifikasi regular vs occasional users)
- **Satuan**: Standar deviasi dari rata-rata hari aktif per bulan

**Interpretasi**:
```
Tinggi (positif)   = regular users (aktif hampir setiap hari)
Rendah (negatif)   = occasional users (jarang menggunakan TransJakarta)
```

---

### 5. **is_weekend** (Integer - Binary)
- **Deskripsi**: Indikator apakah tap-in terjadi pada akhir pekan
- **Nilai**:
  - `0` = Weekday (Senin - Jumat)
  - `1` = Weekend (Sabtu - Minggu)
- **Kegunaan**: Categorical feature untuk segmentasi pola perjalanan
- **Konteks**: Pola commuting beda antara weekday vs weekend

---

### 6. **is_commuter** (Integer - Binary)
- **Deskripsi**: Indikator apakah pengguna terklasifikasi sebagai commuter
- **Nilai**:
  - `0` = Bukan commuter (occasional/casual users)
  - `1` = Commuter (regular daily users)
- **Definisi Commuter**: Criteria dari backend (STEP 04 - Feature Engineering)
  - Biasanya: user aktif dengan n_trips tinggi dan n_days_month tinggi
- **Kegunaan**: Categorical feature untuk validasi hasil clustering

---

## 🔄 Data Preparation Pipeline

File ini adalah output dari **STEP 07** dalam pipeline data_preparation:

```
STEP 00: Data Quality Check
  ↓
STEP 01: Parse DateTime (konversi jam ke desimal, hitung durasi)
  ↓
STEP 02: Filter Durasi (hapus trip > 180 menit)
  ↓
STEP 03: Filter Jam Operasi (05:00-22:00)
  ↓
STEP 04: Feature Engineering (add day_of_week, is_weekend, n_trips, is_commuter)
  ↓
STEP 05: Imputation (fill missing corridorName)
  ↓
STEP 06: Data Cleaning (remove missing, outliers dengan criteria n_trips > 6)
  ↓
STEP 07: Z-Score Normalisasi ← [YOU ARE HERE]
  ↓
tj180_final.csv (Ready untuk GMM & ARM)
```

---

## 📈 Statistik Deskriptif

### Normalized Features (Z-score)
```
Feature              | Mean | Std Dev | Min    | Max
---------------------|------|---------|--------|--------
z_tapIn_hour         | 0.00 | 1.00    | ~-3.0  | ~3.0
z_duration_minutes   | 0.00 | 1.00    | ~-2.5  | ~4.0
z_n_trips            | 0.00 | 1.00    | ~-1.5  | ~2.5
z_n_days_month       | 0.00 | 1.00    | ~-3.0  | ~1.5
```

### Binary Features (Distribution)
```
is_weekend:
  0 (Weekday): ~70-80% dari data
  1 (Weekend): ~20-30% dari data

is_commuter:
  0 (Non-commuter): ~30-40% dari data
  1 (Commuter):     ~60-70% dari data
```

---

## 💾 Scaling Parameters

Original scaling parameters disimpan di:
📁 `data_preparation/artifacts/scaling_params.rds`

Berisi:
- Mean & SD dari setiap kolom numeric sebelum normalisasi
- Berguna untuk de-normalisasi hasil clustering kembali ke skala asli

---

## 🎯 Penggunaan Dataset

### Untuk GMM Clustering (gmm/)
```r
# Load data
data <- read.csv("tj180_final.csv")

# Select features untuk clustering
features <- data[, c("z_tapIn_hour", "z_duration_minutes", 
                      "z_n_trips", "z_n_days_month")]

# Fit GMM
# ...
```

### Untuk Association Rule Mining (arm/)
```r
# Load data
data <- read.csv("tj180_final.csv")

# Create transactions per payCardID + date
# ...
```

---

## ⚠️ Catatan Penting

1. **Data sudah normalized** → Gunakan scaling_params.rds untuk interpretasi ke skala asli
2. **Sudah di-clean** → Tidak ada missing values atau extreme outliers
3. **Binary features** → `is_weekend` dan `is_commuter` harus diperlakukan sebagai categorical
4. **Identitas pengguna tidak ada** → Data sudah di-anonymize (privasi pengguna)
5. **Corridor information tidak ada** → Ada di csv_outputs/ dari data_preparation untuk reference

---

## 📚 Related Files

- **Source raw data** (sudah di-clean): `data_preparation/csv_outputs/STEP_06_cleaned.csv`
- **Scaling parameters**: `data_preparation/artifacts/scaling_params.rds`
- **Data prep scripts**: `data_preparation/`
- **GMM analysis**: `gmm/`
- **ARM analysis**: `arm/`

---

*Generated: 2026-02-24*
