# GMM Analysis -- Gaussian Mixture Model
## Segmentasi Pola Perjalanan Penumpang TransJakarta

Modul clustering menggunakan **Gaussian Mixture Model (GMM)** untuk mengelompokkan 162.719 perjalanan TransJakarta ke dalam segmen-segmen pola mobilitas berdasarkan 3 fitur temporal.

---

## 1. Tujuan

Mengidentifikasi **pola mobilitas penumpang** secara unsupervised berdasarkan:
- **Kapan** penumpang berangkat (tapIn_hour)
- **Kapan** penumpang tiba (tapOut_hour)
- **Berapa lama** perjalanan berlangsung (duration_minutes)

Hasil segmentasi digunakan sebagai input untuk **Association Rule Mining (ARM)** pada tahap selanjutnya.

---

## 2. Diagram Alur GMM

```
┌──────────────────────────────────────────────────────────────────┐
│                  INPUT: tj180_final.csv                          │
│             162,719 rows x 3 cols (Z-scored)                     │
│  ├─ tapIn_hour      (mean=0, sd=1)                              │
│  ├─ tapOut_hour     (mean=0, sd=1)                              │
│  └─ duration_minutes (mean=0, sd=1)                             │
└─────────────────────────┬────────────────────────────────────────┘
                          │
         ┌────────────────▼────────────────────┐
         │  STEP 1: Verifikasi Z-score         │
         │  Cek mean~0, sd~1 tiap fitur        │
         │  Cek NA values = 0                  │
         └────────────────┬────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 2: BIC Computation (mclustBIC)        │
         │                                             │
         │  G range    : 2 -- 15 cluster               │
         │  Model types: EII, VII, EEI, VVI            │
         │  (diagonal covariance -- aman dari SVD)     │
         │                                             │
         │  Output: BIC matrix (14 x 4)                │
         │  Evaluasi 56 kombinasi model                │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 3: Model Selection                    │
         │                                             │
         │  Ranking berdasarkan BIC tertinggi           │
         │  (mclust convention: higher = better)       │
         │                                             │
         │  Best: VVI, G=15 (BIC = -253,578.8)        │
         │  VVI = Variable volume, Variable shape,     │
         │        Identity (axis-aligned) orientation  │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 4: Fit Best Model (Mclust)            │
         │                                             │
         │  Mclust(data, x = bic_result)               │
         │  EM algorithm convergence                   │
         │                                             │
         │  Output: Fitted GMM object                  │
         │  - parameters$mean (cluster centers)        │
         │  - parameters$variance (covariance)         │
         │  - classification (cluster assignments)     │
         │  - parameters$pro (mixing proportions)      │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 5-6: Cluster Summary & Assignment      │
         │                                             │
         │  15 cluster teridentifikasi                 │
         │  Setiap record mendapat label cluster       │
         │  Analisis karakteristik per cluster          │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 7: Save Results                       │
         │                                             │
         │  gmm_model.rds    -- model object           │
         │  pca_model.rds    -- PCA projection         │
         │  gmm_dataset.csv  -- data + cluster label   │
         │  gmm_clusters.txt -- ringkasan statistik    │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 8: Visualization (PDF 4 halaman)      │
         │                                             │
         │  Page 1: BIC curve per model type           │
         │  Page 2: Scatter plots + bar chart          │
         │  Page 3: PCA 2D projection                  │
         │  Page 4: Cluster centers heatmap            │
         └─────────────────────────────────────────────┘
```

### Diagram Model Selection

```
   Model Types Tested (Diagonal Covariance Only)
   ─────────────────────────────────────────────

   EII : Equal volume, Equal shape, Identity orientation
         (spherical, same size)

   VII : Variable volume, Equal shape, Identity orientation
         (spherical, different sizes)

   EEI : Equal volume, Equal shape, Identity orientation
         (ellipsoidal axis-aligned, same shape)

   VVI : Variable volume, Variable shape, Identity orientation
         (ellipsoidal axis-aligned, different shapes)   ← TERPILIH

   ┌─────────────────────────────────────────────────┐
   │  Mengapa hanya diagonal models?                 │
   │                                                 │
   │  Non-diagonal models (VEE, EVE, VVE, EEE)      │
   │  menyebabkan SVD error pada dataset ini         │
   │  karena near-singular covariance matrices.      │
   │  Diagonal models numerically stable dan         │
   │  memberikan BIC yang baik.                      │
   └─────────────────────────────────────────────────┘
```

---

## 3. Metodologi GMM

### 3.1 Gaussian Mixture Model

GMM mengasumsikan data berasal dari campuran $K$ distribusi Gaussian:

$$p(x) = \sum_{k=1}^{K} \pi_k \cdot \mathcal{N}(x \mid \mu_k, \Sigma_k)$$

dimana:
- $\pi_k$ = mixing proportion (bobot cluster $k$)
- $\mu_k$ = mean vector (pusat cluster)
- $\Sigma_k$ = covariance matrix (bentuk cluster)

### 3.2 Estimasi Parameter (EM Algorithm)

1. **E-step:** Hitung probabilitas posterior setiap data point terhadap setiap cluster
2. **M-step:** Update parameter ($\pi_k, \mu_k, \Sigma_k$) berdasarkan posterior
3. **Iterate** sampai konvergensi (log-likelihood stabil)

### 3.3 Model Selection (BIC)

$$BIC = 2 \cdot \ln(L) - p \cdot \ln(n)$$

- $L$ = maximized likelihood
- $p$ = jumlah parameter model
- $n$ = jumlah data points
- **Higher BIC = better** (mclust convention)

---

## 4. Hasil Clustering

### Distribusi Cluster (15 Cluster)

| Cluster | Records | % | tapIn (Z) | tapOut (Z) | Duration (Z) | Interpretasi |
|---------|---------|---|-----------|------------|--------------|-------------|
| 15 | 17,890 | 11.0% | +0.78 | +0.79 | +0.40 | Siang-sore, durasi sedang |
| 2 | 13,913 | 8.6% | +1.21 | +1.20 | +0.37 | Sore hari, durasi sedang |
| 10 | 13,518 | 8.3% | +0.98 | +0.94 | -0.08 | Siang, durasi pendek |
| 9 | 13,484 | 8.3% | -1.03 | -1.07 | -0.98 | Pagi awal, durasi pendek |
| 6 | 12,808 | 7.9% | +0.97 | +1.04 | +1.18 | Siang, durasi panjang |
| 14 | 12,012 | 7.4% | -1.14 | -1.19 | -1.08 | Pagi, durasi pendek |
| 4 | 11,431 | 7.0% | -1.28 | -1.32 | -1.11 | Pagi sangat awal, durasi pendek |
| 7 | 10,116 | 6.2% | -1.05 | -0.93 | +0.86 | Pagi, durasi panjang |
| 3 | 9,744 | 6.0% | -0.52 | -0.44 | +0.73 | Pagi-siang, durasi panjang |
| 5 | 5,980 | 3.7% | +1.37 | +1.41 | +1.08 | Sore-malam, durasi panjang |
| ... | ... | ... | ... | ... | ... | ... |

### Pola Utama yang Teridentifikasi

1. **Commuter Pagi (Cluster 4, 9, 14):** tapIn pagi awal, durasi pendek -- tipikal pekerja
2. **Commuter Sore (Cluster 2, 10):** tapIn siang-sore, durasi pendek-sedang -- pulang kerja
3. **Perjalanan Panjang (Cluster 5, 6, 7):** durasi tinggi -- rute jauh atau transit
4. **Mid-day Traveler (Cluster 12, 15):** jam tengah hari, pola general

---

## 5. Struktur File

```
gmm/
├── gmm_analysis.r          <- Script utama (Rscript gmm/gmm_analysis.r)
├── gmm_model.rds           <- Fitted mclust model object (~13MB)
├── pca_model.rds           <- PCA projection model (~2.7MB)
├── gmm_dataset.csv         <- 162,719 rows: cluster + 3 features
├── gmm_clusters.txt        <- Ringkasan cluster (human-readable)
├── gmm_visualization.pdf   <- 4 halaman visualisasi
└── README.md               <- Dokumentasi ini
```

---

## 6. Eksekusi

```bash
# Dari project root (transportasi3/)
Rscript gmm/gmm_analysis.r
```

### Dependensi
- R >= 4.5.1
- Packages: `mclust`, `readr`, `dplyr`, `ggplot2`, `gridExtra`, `tidyr`

### Prasyarat
- File `tj180_final.csv` harus sudah ada di root (output dari data_preparation pipeline)
- Jalankan `Rscript data_preparation/run_all.r` terlebih dahulu jika belum

---

## 7. Catatan untuk Skripsi

- **BAB III (Metodologi):** Diagram alur GMM, penjelasan BIC, EM algorithm
- **BAB IV (Hasil):** Tabel distribusi cluster, interpretasi pola, visualisasi
- **Justifikasi VVI model:** Cluster memiliki bentuk & ukuran berbeda -- sesuai ekspektasi pola mobilitas yang heterogen
- **Justifikasi G=15:** BIC tertinggi; jumlah cluster cukup granular untuk menangkap variasi pola penumpang

---

**Version:** 1.0
**Last Updated:** February 2026
**Input:** tj180_final.csv (output data_preparation pipeline)
**Output:** gmm_dataset.csv (input untuk ARM analysis)
