# Alur Penelitian — GMM Clustering

## Gambaran Umum Pipeline

**INPUT**: tj180_final.csv (168.132 baris × 4 kolom: z_tapIn_hour, z_duration_minutes, is_weekend, is_commuter)

**→ STEP 01** Data Understanding
  - Analisis deskriptif, korelasi, uji normalitas
  - Keputusan: hanya fitur KONTINU (z_tapIn_hour, z_duration_minutes)
  - Output: feature_stats.csv, normality_test.csv

**→ STEP 02** GMM Fitting (K=2..10, model EII/VII/EEE/VVV)
  - Fit 4 model types per K, pilih terbaik (BIC tertinggi)
  - Output: bic_scores.csv, bic_all_models.csv, gmm_models.rds

**→ STEP 03** Evaluasi & Seleksi K Optimal
  - Skor komposit: BIC delta (40%) + Silhouette (40%) + Entropy (20%)
  - Hasilnya: K=3 adalah optimal
  - Output: evaluation_scores.csv, optimal_k.txt

**→ STEP 04** Penugasan Cluster
  - Load model K=3 (VVV), assign cluster label hard & soft
  - Output: cluster_assignments.csv, cluster_probabilities.csv

**→ STEP 05** Profiling & Pelabelan
  - Gabung cluster ke data_clean, hitung profil per cluster
  - Beri label semantik otomatis
  - Output: cluster_profiles.csv, cluster_labeled.csv

**OUTPUT AKHIR**: cluster_labeled.csv (168.132 baris × 26 kolom, + cluster & label)

---

## Transformasi Data per Step

### STEP 01 — Input → Analisis

| Kondisi           | Detail                                               |
|-------------------|------------------------------------------------------|
| **File input**    | `tj180_final.csv` — 168.132 baris × 4 kolom         |
| **Kolom input**   | `z_tapIn_hour`, `z_duration_minutes`, `is_weekend`, `is_commuter` |
| **Temuan kunci**  | `is_weekend` & `is_commuter` biner → melanggar asumsi Gaussian |
| **Korelasi**      | `is_weekend ↔ is_commuter` = −0.52 (kuat negatif)   |
| **Keputusan**     | Hanya gunakan `z_tapIn_hour` + `z_duration_minutes` untuk clustering |
| **Output**        | `feature_stats.csv`, `normality_test.csv`            |

---

### STEP 02 — Fitting Model

| K  | Model Terbaik | BIC         | LogLik      |
|----|---------------|-------------|-------------|
| 2  | VVV           | -738.913,91 | -369.390,78 |
| 3  | VVV           | -700.562,12 | -350.178,78 |
| 4  | VVV           | -692.415,29 | -346.069,27 |
| 5  | VVV           | -686.710,80 | -343.180,93 |
| 6  | VVV           | -683.418,89 | -341.498,87 |
| 7  | VVV           | -675.506,42 | -337.506,55 |
| 8  | VVV           | -669.809,83 | -334.622,15 |
| 9  | VVV           | -666.390,00 | -332.876,13 |
| 10 | VVV           | -665.410,11 | -332.350,09 |

> VVV terpilih di semua K — menunjukkan cluster memiliki bentuk dan orientasi
> ellipsoidal yang berbeda-beda, bukan spherical.

---

### STEP 03 — Evaluasi & Seleksi K

| K  | BIC          | ΔBIC       | Silhouette | Entropy | Komposit |
|----|--------------|------------|------------|---------|----------|
| 2  | -738.913,91  | —          | 0.5088     | 0.0082  | 0.6000   |
| **3** | **-700.562,12** | **38.351** | **0.4182** | **0.0882** | **0.6117** ← |
| 4  | -692.415,29  | 8.146      | 0.3477     | 0.1882  | 0.4856   |
| 5  | -686.710,80  | 5.704      | 0.2934     | 0.2447  | 0.3947   |
| 6  | -683.418,89  | 3.291      | 0.2831     | 0.2979  | 0.3702   |
| 7  | -675.506,42  | 7.912      | 0.3006     | 0.3802  | 0.4068   |
| 8  | -669.809,83  | 5.696      | 0.2957     | 0.4391  | 0.4023   |
| 9  | -666.390,00  | 3.419      | 0.3053     | 0.4305  | 0.4419   |
| 10 | -665.410,11  | 979        | 0.2899     | 0.4478  | 0.4121   |

**K = 3 dipilih** karena:
- Lompatan BIC terbesar (38.351 → 5.19% peningkatan) dari K=2 ke K=3
- Silhouette masih baik (0.42) sebelum menurun drastis di K=4+
- Entropy rendah (0.09) — 89.5% observasi memiliki kepastian ≥ 0.90

---

### STEP 04 — Penugasan Cluster

| Komponen | π (Mixing Proportion) | mean z_tapIn | mean z_duration |
|----------|----------------------|--------------|-----------------|
| 1        | 0.2108               | -1.1578      | -1.1048         |
| 2        | 0.3107               | -0.7466      | +0.1037         |
| 3        | 0.4785               | +0.9948      | +0.4194         |

**Statistik kepastian:**
- Rata-rata max-probability: **0.967** (sangat tinggi)
- Observasi dengan prob ≥ 0.90: **150.485 (89.5%)**
- Observasi ambigus (prob < 0.60): **2.338 (1.4%)**

---

### STEP 05 — Profil Cluster Final

| Cluster | Label              | N Obs  | % Total | Jam Tap-In | Durasi | % Commuter | % Weekend |
|---------|--------------------|--------|---------|------------|--------|------------|-----------|
| 1       | **Commuter Pagi Dini** | 37.365 | 22.2% | 06:12 ± 0.6j | 40 ± 12 mnt | 96% | 21% |
| 2       | **Commuter Pagi**      | 50.343 | 29.9% | 08:30 ± 1.5j | 75 ± 29 mnt | 80% | 16% |
| 3       | **Commuter Sore**      | 80.424 | 47.8% | 18:00 ± 1.6j | 83 ± 22 mnt | 84% | 11% |

---

## Alur Keputusan Pemilihan K

**Apakah ΔBIC > 5%?**
  → Ya: Kandidat kuat
  → Tidak: Skip

**Apakah Silhouette ≥ 0.35?**
  → Ya: Tetap kandidat
  → Tidak: Penalti (-0.2 komposit)

**Apakah Entropy < 0.30?**
  → Ya: Bonus (+0.2 komposit)
  → Tidak: Nilai normal

**Hasil**: Pilih K dengan skor komposit tertinggi → **K = 3 ✓**

---

## Catatan Teknis

### Mengapa VVV selalu menang?

Model VVV (Ellipsoidal Variable Volume, Shape, and Orientation) memungkinkan
setiap cluster Gaussian memiliki bentuk bebas. Ini sesuai karena:
- Cluster "Commuter Pagi Dini" (C1): cluster ketat di sudut kiri bawah
- Cluster "Commuter Pagi" (C2): cluster lebih tersebar (durasi bervariasi)
- Cluster "Commuter Sore" (C3): cluster terbesar, oriented diagonal

Model EII/VII (spherical) terlalu kaku untuk pola perjalanan yang memiliki
korelasi antara jam tap-in dan durasi (r = 0.419).

### Mengapa tidak K=2?

K=2 menghasilkan silhouette lebih baik (0.51) tetapi hanya memisahkan
"penumpang pagi" vs "penumpang sore" — kurang informatif untuk penelitian.
K=3 menambahkan wawasan tentang **pola awal vs puncak pagi**, yang secara
praktis lebih berguna untuk manajemen kapasitas TransJakarta.

### Batasan

- GMM mengasumsikan distribusi Gaussian; `z_tapIn_hour` memiliki distribusi
  multimodal nyata (jam 6-9 dan jam 16-19 banyak penumpang). GMM tetap bekerja
  melalui mixture, tetapi bukan distribusi Gaussian tunggal.
- Subsample n=5000 untuk silhouette mungkin tidak sepenuhnya representatif untuk
  data 168K baris; namun, dengan pengacakan yang konsisten (set.seed=42), hasil
  stabil antar runs.
