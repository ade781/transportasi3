# GMM — Gaussian Mixture Model Clustering

## Tujuan

Mengelompokkan penumpang TransJakarta berdasarkan pola perjalanan menggunakan
**Gaussian Mixture Model (GMM)** — pendekatan *model-based clustering* yang
memodelkan setiap cluster sebagai komponen distribusi Gaussian dalam campuran
(mixture). Hasil akhir berupa K cluster dengan label semantik yang
mencerminkan segmen perilaku penumpang.

---

## Latar Belakang Metodologi

### Mengapa GMM?

| Metode     | Asumsi Cluster | Probabilitas? | Keterangan               |
|------------|----------------|---------------|--------------------------|
| K-Means    | Spherical      | ❌            | Sederhana, kaku          |
| GMM        | Ellipsoidal    | ✅ Soft       | Fleksibel, probabilistik |
| DBSCAN     | Bebas bentuk   | ❌            | Sensitif terhadap noise  |

GMM dipilih karena:
1. **Soft assignment** — setiap observasi memiliki probabilitas keanggotaan di
   setiap cluster, bukan hanya label tunggal.
2. **Fleksibilitas bentuk** — model VVV memungkinkan tiap Gaussian memiliki
   volume, bentuk, dan orientasi berbeda.
3. **Kriteria seleksi formal** — BIC (Bayesian Information Criterion) menghukum
   kompleksitas model berlebih.

### Koreksi: Fitur yang Digunakan

Versi awal menggunakan 4 fitur (`z_tapIn_hour`, `z_duration_minutes`,
`is_weekend`, `is_commuter`), menghasilkan BIC yang terus naik hingga K=15+
(tidak ada elbow). Investigasi menunjukkan penyebabnya:

- `is_weekend` dan `is_commuter` adalah variabel **biner (Bernoulli)**, bukan
  Gaussian. Separasi biner selalu terlihat "lebih baik" seiring naiknya K.
- Korelasi `is_weekend ↔ is_commuter` = −0.52 (kuat), menciptakan 2 cluster
  artifisial.

**Solusi:** Clustering hanya pada fitur **kontinu** berstandarisasi:
- `z_tapIn_hour` (jam tap-in, z-score)
- `z_duration_minutes` (durasi perjalanan, z-score)

`is_weekend` dan `is_commuter` tetap digunakan pada tahap **profiling**.

---

## Struktur Pipeline

```
01_data_understanding.r   → Eksplorasi & validasi fitur
02_gmm_fitting.r          → Fitting GMM K=2..10
03_gmm_evaluation.r       → Seleksi K optimal (BIC + Silhouette + Entropy)
04_gmm_assignment.r       → Penugasan cluster final
05_gmm_profiling.r        → Profiling & pelabelan semantik
```

Jalankan semua sekaligus:
```powershell
Rscript gmm/run_all_gmm.r
```

---

## Deskripsi Step-by-Step

### STEP 01 — Data Understanding

**File:** `01_data_understanding.r`

Melakukan eksplorasi mendalam terhadap fitur sebelum clustering:

| Analisis                          | Tujuan                                              |
|-----------------------------------|-----------------------------------------------------|
| Statistik deskriptif (mean, sd, skewness, kurtosis) | Memahami distribusi tiap fitur  |
| Matriks korelasi Pearson          | Mendeteksi multikolinearitas antar fitur            |
| Distribusi variabel biner         | Mengidentifikasi ketidakseimbangan kelas            |
| Uji normalitas KS (n=2000)        | Memvalidasi asumsi Gaussian untuk tiap fitur        |
| Keputusan pemilihan fitur         | Mendokumentasikan alasan inklusi/eksklusi fitur     |

**Output:**
- `gmm/hasil/feature_stats.csv` — statistik deskriptif + skewness/kurtosis
- `gmm/hasil/normality_test.csv` — hasil uji KS per fitur

---

### STEP 02 — GMM Fitting

**File:** `02_gmm_fitting.r`

Fitting GMM untuk setiap K dari 2 sampai 10, menggunakan 4 tipe model per K:

| Kode | Deskripsi                              | Volume | Bentuk | Orientasi |
|------|----------------------------------------|--------|--------|-----------|
| EII  | Spherical, volume & bentuk sama        | E      | I      | I         |
| VII  | Spherical, volume berbeda              | V      | I      | I         |
| EEE  | Ellipsoidal, semua parameter sama      | E      | E      | E         |
| VVV  | Ellipsoidal, semua parameter berbeda   | V      | V      | V         |

Untuk setiap K, model dengan BIC tertinggi (paling tidak negatif) dipilih
sebagai representasi K tersebut.

**Parameter:**
```r
K_range     <- 2:10
MODEL_NAMES <- c("EII", "VII", "EEE", "VVV")
set.seed(42)
```

**Output:**
- `gmm/hasil/bic_scores.csv` — BIC terbaik per K (9 baris)
- `gmm/hasil/bic_all_models.csv` — semua kombinasi K × tipe model (36 baris)
- `gmm/hasil/gmm_models.rds` — 9 model tersimpan (satu per K)

---

### STEP 03 — Evaluasi & Seleksi K Optimal

**File:** `03_gmm_evaluation.r`

Menggunakan **3 kriteria** untuk memilih K yang paling optimal:

#### a. BIC (Bayesian Information Criterion)

$$\text{BIC} = -2\ln\hat{L} + k \cdot \ln(n)$$

$\Delta\text{BIC}$ = perbedaan BIC antar K yang berdekatan. Penurunan drastis
kemudian melandai menandakan elbow.

#### b. Silhouette Coefficient

$$s(i) = \frac{b(i) - a(i)}{\max\{a(i), b(i)\}}$$

Dihitung pada subsample n=5000 untuk efisiensi. Nilai mendekati 1.0 = cluster
sangat terpisah.

#### c. Classification Entropy

$$H = -\frac{1}{n}\sum_{i=1}^{n} \sum_{k=1}^{K} z_{ik} \ln(z_{ik})$$

Entropy rendah = penugasan cluster pasti (sedikit ambiguitas).

#### Skor Komposit

```
composite = 0.40 × BIC_norm + 0.40 × silhouette_norm + 0.20 × (1 - entropy_norm)
```

K dengan skor komposit tertinggi dipilih sebagai K optimal.

**Output:**
- `gmm/hasil/evaluation_scores.csv` — semua metrik per K
- `gmm/hasil/optimal_k.txt` — satu baris berisi K optimal

---

### STEP 04 — Penugasan Cluster

**File:** `04_gmm_assignment.r`

Menggunakan model K optimal untuk menetapkan cluster ke setiap observasi:

1. Membaca `optimal_k.txt` dan mengekstrak model terbaik dari `gmm_models.rds`.
2. Menampilkan **mixing proportions** (π) per komponen Gaussian.
3. Menganalisis **soft assignment certainty** — persentase observasi dengan
   probabilitas keanggotaan ≥ 0.90 dan < 0.60 (ambigus).

**Output:**
- `gmm/hasil/gmm_model.rds` — model final (K optimal)
- `gmm/hasil/cluster_assignments.csv` — 168.132 baris × kolom cluster + fitur
- `gmm/hasil/cluster_probabilities.csv` — probabilitas keanggotaan tiap cluster

---

### STEP 05 — Profiling & Pelabelan

**File:** `05_gmm_profiling.r`

Menggabungkan hasil clustering dengan data lengkap (`data_clean.csv`) untuk
menghitung profil statistik **menggunakan semua fitur** (termasuk biner):

| Kolom profil         | Deskripsi                              |
|----------------------|----------------------------------------|
| `n_obs`, `pct_obs`   | Ukuran cluster                         |
| `mean_z_tapIn`       | Rata-rata z-score jam tap-in           |
| `mean_z_duration`    | Rata-rata z-score durasi               |
| `mean_tapIn_hour`    | Jam tap-in rata-rata (jam nyata)       |
| `sd_tapIn_hour`      | Standar deviasi jam tap-in             |
| `mean_duration_min`  | Durasi perjalanan rata-rata (menit)    |
| `sd_duration_min`    | Standar deviasi durasi                 |
| `pct_weekend`        | Persentase perjalanan akhir pekan      |
| `pct_commuter`       | Persentase penumpang commuter          |
| `mean_n_trips`       | Rata-rata jumlah trip per bulan        |
| `mean_n_days_month`  | Rata-rata hari aktif per bulan         |
| `top_corridor`       | Koridor paling sering                  |
| `label`              | Label semantik cluster                 |

**Logika pelabelan:**

```
pct_weekend ≥ 60           → "Penumpang Akhir Pekan"
pct_commuter ≥ 75 & tapIn < 7.5  → "Commuter Pagi Dini"
pct_commuter ≥ 75 & tapIn ≤ 10   → "Commuter Pagi"
pct_commuter ≥ 75 & tapIn ≥ 15   → "Commuter Sore"
pct_commuter ≥ 75 & lainnya      → "Commuter Siang"
pct_commuter < 50 & tapIn ≤ 9    → "Penumpang Pagi Non-Reguler"
...
```

**Output:**
- `gmm/hasil/cluster_profiles.csv` — profil statistik per cluster
- `gmm/hasil/cluster_labeled.csv` — 168.132 baris dengan kolom `cluster` + `label`

---

## Visualisasi

| File                          | Output PNG                          | Deskripsi                               |
|-------------------------------|-------------------------------------|-----------------------------------------|
| `viz_distribution.r`          | `plot_feature_distributions.png`    | 6 panel distribusi fitur + korelasi     |
| `viz_bic.r`                   | `plot_bic_curve.png`                | 4 panel: BIC, ΔBIC, silhouette, komposit|
| `viz_silhouette.r`            | `plot_silhouette.png`               | Kurva + violin silhouette per cluster   |
| `viz_cluster.r`               | `plot_cluster_scatter.png`          | 4 panel scatter + ellips + label        |
| `viz_profil.r`                | `plot_cluster_profiles.png`         | Bar chart profil 4 metrik utama         |
| `viz_heatmap.r`               | `plot_heatmap.png`                  | Heatmap karakteristik cluster           |

Jalankan semua visualisasi:
```powershell
Set-Location "c:\...\transportasi3"  
Get-ChildItem gmm/visualisasi/*.r | ForEach-Object { Rscript $_.FullName }
```

---

## Struktur File

```
gmm/
├── 01_data_understanding.r     ← STEP 01
├── 02_gmm_fitting.r            ← STEP 02
├── 03_gmm_evaluation.r         ← STEP 03
├── 04_gmm_assignment.r         ← STEP 04
├── 05_gmm_profiling.r          ← STEP 05
├── run_all_gmm.r               ← Jalankan semua step
├── README.md                   ← Dokumentasi ini
├── alur_penelitian.md          ← Diagram alur + tabel transformasi
├── hasil/
│   ├── feature_stats.csv       ← Output STEP 01
│   ├── normality_test.csv      ← Output STEP 01
│   ├── bic_scores.csv          ← Output STEP 02
│   ├── bic_all_models.csv      ← Output STEP 02
│   ├── gmm_models.rds          ← Output STEP 02
│   ├── evaluation_scores.csv   ← Output STEP 03
│   ├── optimal_k.txt           ← Output STEP 03 (K=3)
│   ├── gmm_model.rds           ← Output STEP 04
│   ├── cluster_assignments.csv ← Output STEP 04
│   ├── cluster_probabilities.csv ← Output STEP 04
│   ├── cluster_profiles.csv    ← Output STEP 05
│   └── cluster_labeled.csv     ← Output STEP 05
└── visualisasi/
    ├── viz_distribution.r
    ├── viz_bic.r
    ├── viz_silhouette.r
    ├── viz_cluster.r
    ├── viz_profil.r
    ├── viz_heatmap.r
    └── *.png                   ← Plot hasil (6 file)
```

---

## Hasil (K = 3)

| Cluster | Label              | N Obs  | % | Jam Tap-In | Durasi  | % Commuter |
|---------|--------------------|--------|---|------------|---------|------------|
| 1       | Commuter Pagi Dini | 37.365 | 22.2% | 06:12 | 40 mnt | 96% |
| 2       | Commuter Pagi      | 50.343 | 29.9% | 08:30 | 75 mnt | 80% |
| 3       | Commuter Sore      | 80.424 | 47.8% | 18:00 | 83 mnt | 84% |

**Interpretasi:**
- **Commuter Pagi Dini (C1):** Penumpang sangat awal (~06:00), hampir seluruhnya
  commuter (96%), durasi perjalanan relatif pendek (40 mnt).
- **Commuter Pagi (C2):** Penumpang jam sibuk pagi (~08:30), mayoritas commuter
  (80%), durasi lebih panjang (75 mnt) — kemungkinan rute lebih jauh.
- **Commuter Sore (C3):** Penumpang perjalanan pulang (~18:00), cluster terbesar
  (47.8%), durasi mirip C2 (83 mnt).

---

## Dependensi R

```r
library(mclust)        # GMM fitting dan BIC
library(cluster)       # Silhouette coefficient
library(dplyr)         # Manipulasi data
library(readr)         # Baca/tulis CSV
library(ggplot2)       # Visualisasi
library(patchwork)     # Panel layout
library(ggrepel)       # Label non-overlapping
library(RColorBrewer)  # Palet warna
library(reshape2)      # Melt data frame
library(tidyr)         # Pivot tabel
library(moments)       # Skewness & kurtosis
library(hexbin)        # Hexbin scatter plot
```

Instalasi otomatis (jika ada yang belum terpasang):
```r
pkgs <- c("mclust","cluster","dplyr","readr","ggplot2","patchwork",
          "ggrepel","RColorBrewer","reshape2","tidyr","moments","hexbin")
install.packages(setdiff(pkgs, installed.packages()[,"Package"]))
```
