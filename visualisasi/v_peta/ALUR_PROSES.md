# Alur Proses Analisis Pola Mobilitas Penumpang TransJakarta
## Penerapan Gaussian Mixture Model dan Association Rule Mining
### (Dokumen Proses untuk Skripsi)

---

## 1. Gambaran Umum

Penelitian ini menganalisis **189.500 transaksi** penumpang TransJakarta
(April 2023) untuk mengidentifikasi pola mobilitas menggunakan dua metode:

1. **GMM (Gaussian Mixture Model)** — Soft clustering berbasis probabilitas
   untuk mengelompokkan perjalanan berdasarkan pola waktu.
2. **ARM (Association Rule Mining)** — Algoritma FP-Growth untuk menemukan
   aturan asosiasi antar atribut perjalanan.

Alur keseluruhan:

```
  Data Mentah (189.500)
       │
       ▼
  ┌───────────────┐
  │ Data Preparation │  7 langkah pembersihan & transformasi
  │ (Pipeline R)     │  → 162.719 record bersih
  └───────┬─────────┘
          │
    ┌─────┴─────┐
    ▼           ▼
┌────────┐  ┌────────┐
│  GMM   │  │  ARM   │
│ Soft   │→→│FP-Growth│
│Cluster │  │ Rules  │
└────┬───┘  └────┬───┘
     │           │
     ▼           ▼
  ┌───────────────┐
  │  Visualisasi  │  Grafik, peta jakarta, tabel
  └───────────────┘
```

---

## 2. Data Preparation (7 Langkah)

| Langkah | Proses | Hasil |
|---------|--------|-------|
| **Step 1** | Konversi format datetime (`tapInTime`, `tapOutTime`) | Parsing tanggal & jam |
| **Step 2** | Imputasi missing values | Mengisi `payCardID`, `corridorID`, dll. |
| **Step 3** | Hapus transaksi tidak lengkap (tap-in tanpa tap-out) | Drop baris incomplete |
| **Step 4** | Seleksi fitur temporal (jam berangkat, jam tiba) | Fokus kolom waktu |
| **Step 5** | Konversi jam ke desimal, filter 05:00–22:00 | Jam operasional saja |
| **Step 6** | Hitung durasi (menit), hapus outlier durasi | `duration_minutes` |
| **Step 7** | Normalisasi Z-score (mean=0, sd=1) | Siap untuk GMM |

**Input:** `tj180.csv` (189.500 baris, 22 kolom)  
**Output:** `tj180_final.csv` (162.719 baris, 3 kolom Z-scored)

### Fitur yang Digunakan:
- `tapIn_hour` — Jam keberangkatan (desimal, Z-scored)
- `tapOut_hour` — Jam kedatangan (desimal, Z-scored)
- `duration_minutes` — Durasi perjalanan (menit, Z-scored)

---

## 3. GMM — Gaussian Mixture Model (Soft Clustering)

### 3.1 Mengapa GMM?
GMM adalah **soft clustering** yang menghasilkan **posterior probability**
untuk setiap observasi ke semua cluster, bukan hanya satu label keras.
Ini memungkinkan:
- Mengetahui seberapa "yakin" model terhadap pengelompokan
- Mengidentifikasi observasi ambigu di perbatasan cluster
- Mengukur overlap antar cluster secara probabilistik

### 3.2 Proses:
1. **Model Selection**: `mclustBIC()` mengevaluasi berbagai model (VEI, VVI, 
   VVV, dll.) dan jumlah cluster (G = 1–20)
2. **Model Terpilih**: **VVI** (varying volume, varying shape, axis-aligned)
   dengan **G = 15** cluster
3. **BIC**: -252.066,49 (Bayesian Information Criterion)

### 3.3 Output Soft Clustering:
Setiap observasi (162.719) mendapatkan:
- **15 kolom probability** (`prob_cluster_1` s.d. `prob_cluster_15`)
  — jumlah per baris = 1.0
- **`cluster`** — argmax dari posterior (hard assignment)
- **`max_prob`** — probability tertinggi (confidence)
- **`uncertainty`** — 1 − max_prob

### 3.4 Kualitas Soft Clustering:
| Kategori | Jumlah | Persentase |
|----------|--------|------------|
| max_prob ≥ 0.99 (sangat yakin) | 75.822 | 46,6% |
| max_prob ≥ 0.90 (yakin) | 119.836 | 73,6% |
| max_prob < 0.70 (ambigu) | 17.544 | 10,8% |
| **Mean uncertainty** | — | **0,0847** |

> Mayoritas observasi (73,6%) memiliki confidence ≥ 90%, menunjukkan
> model GMM memberikan pengelompokan yang cukup tegas.

---

## 4. ARM — Association Rule Mining (FP-Growth)

### 4.1 Diskreditisasi Atribut:
Sebelum ARM, fitur kontinu didiskretisasi:

| Atribut | Kategori |
|---------|----------|
| **Waktu Berangkat** | Subuh (05-07), PagiRush (07-09), Pagi (09-12), Siang (12-15), SoreRush (15-18), Malam (18-22) |
| **Waktu Tiba** | TibaSubuh, TibaPagiRush, TibaPagi, TibaSiang, TibaSoreRush, TibaMalam |
| **Durasi** | Singkat (<30m), Sedang (30-60m), Normal (60-90m), Lama (90-120m), SangatLama (>120m) |
| **Tipe Hari** | Weekday, Weekend |
| **Segmen GMM** | Cluster_1 s.d. Cluster_15 (dari hard assignment GMM) |

### 4.2 Algoritma:
- **Metode**: FP-Growth (implementasi via `eclat` + `ruleInduction`)
- **Min Support**: 0,02 (2%)
- **Min Confidence**: 0,50 (50%)

### 4.3 Hasil:
- **390 frequent itemsets**
- **294 association rules** (285 dengan lift > 1)
- **Lift tertinggi**: 21,57 — `{Siang(12-15)} ⟺ {Cluster_8}`

### 4.4 Contoh Aturan Penting:
| Rule | Support | Confidence | Lift |
|------|---------|-----------|------|
| {Siang(12-15)} → {Cluster_8} | 0,025 | 100% | 21,57 |
| {Cluster_8} → {TibaSiang(12-15)} | 0,029 | 61,7% | 21,31 |
| {Cluster_6} → {Subuh(05-07)} | 0,068 | 100% | 16,51 |

> Rules ini menunjukkan hubungan kuat antara waktu perjalanan dan
> segmen penumpang, misalnya cluster 8 secara eksklusif terdiri
> dari perjalanan siang hari.

---

## 5. Visualisasi

### 5.1 Folder Visualisasi:

| Folder | Isi | Jumlah File |
|--------|-----|-------------|
| `v_data_prep` | Distribusi fitur, pipeline retention, missing values, boxplot, violin | ~23 |
| `v_gmm` | BIC, PCA scatter, cluster profiles, **posterior probability**, entropy, mixing proportions | ~15 |
| `v_arm` | Item frequency, top rules by lift, heatmap cluster×waktu, support/confidence scatter | ~15 |
| `v_peta` | Peta Jakarta: sebaran halte, heatmap density, rute populer, koridor, **leaflet interaktif** | ~18 |

### 5.2 Peta Jakarta (v_peta):
Menggunakan data latitude/longitude dari 8.297 halte unik TransJakarta:
- Scatter plot sebaran semua halte
- Heatmap kepadatan tap-in dan tap-out
- Warna cluster GMM dominan per halte
- Peta per waktu (6 periode)
- Top 20 rute OD (Origin-Destination) terpopuler
- Top 10 koridor
- 3 peta interaktif (Leaflet HTML)

---

## 6. Ringkasan Alur Teknis

```
tj180.csv (189.500 baris, 22 kolom)
    │
    ├─── Step 1: Format datetime
    ├─── Step 2: Impute missing
    ├─── Step 3: Drop incomplete
    ├─── Step 4: Feature selection (waktu)
    ├─── Step 5: Decimal hour + filter 05-22
    ├─── Step 6: Duration + outlier removal
    └─── Step 7: Z-score normalization
              │
              ▼
    tj180_final.csv (162.719 × 3 Z-scored)
              │
              ├───────────────────────────┐
              ▼                           ▼
    ┌──────────────────┐      ┌──────────────────┐
    │   GMM (mclust)   │      │   Diskretisasi   │
    │ VVI, G=15        │      │ 5 atribut, 34    │
    │ BIC=-252.066     │      │ item unik        │
    │                  │      └────────┬─────────┘
    │ Output:          │               │
    │ - 15 posterior   │               ▼
    │   prob per obs   │      ┌──────────────────┐
    │ - cluster label  │──→→──│  ARM (FP-Growth) │
    │ - uncertainty    │      │ 294 rules        │
    └──────────────────┘      │ max lift 21.57   │
                              └──────────────────┘
              │                        │
              ▼                        ▼
    ┌──────────────────────────────────────────┐
    │         VISUALISASI (70+ grafik)         │
    │  v_data_prep | v_gmm | v_arm | v_peta   │
    └──────────────────────────────────────────┘
```

---

## 7. Tools & Environment

| Komponen | Detail |
|----------|--------|
| **Bahasa** | R 4.5.1 |
| **GMM** | Package `mclust` 6.1.2 |
| **ARM** | Package `arules` (eclat + ruleInduction) |
| **Visualisasi** | `ggplot2`, `leaflet`, `sf`, `gridExtra` |
| **Data** | TransJakarta April 2023 (180 hari operasional) |
| **Normalisasi** | Z-score (mean=0, sd=1) per fitur |

---

*Dokumen ini dibuat sebagai ringkasan alur proses analisis untuk keperluan skripsi.*
