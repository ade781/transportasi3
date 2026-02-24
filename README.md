# TransJakarta Trip Pattern Analysis

**Penelitian**: Penerapan Gaussian Mixture Model dan Association Rule Mining pada Data TransJakarta untuk Analisis Pola Mobilitas Penumpang

---

## 📋 Project Overview

Proyek ini menganalisis pola perjalanan penumpang TransJakarta menggunakan dua pendekatan:

1. **Gaussian Mixture Model (GMM)** - Clustering analysis untuk segmentasi pengguna
2. **Association Rule Mining (ARM)** - Frequent pattern discovery untuk melihat kombinasi koridor yang sering digunakan

---

## 📁 Project Structure

```
transportasi3/
├── README.md                          # File ini
├── DATA_DICTIONARY.md                 # Penjelasan lengkap dataset
├── VISUALISASI_SUMMARY.md             # Ringkasan visualisasi
├── VISUALISASI_DOKUMENTASI.md         # Dokumentasi visualisasi
│
├── tj180.csv                          # Raw data (dikecualikan dari git)
├── tj180_final.csv                    # Final prepared dataset (dikecualikan dari git)
│
├── data_preparation/                  # Pipeline data cleaning & preprocessing
│   ├── 00_data_quality.r              # Data quality assessment
│   ├── 01_parse_datetime.r            # Parse datetime + durasi
│   ├── 02_filter_durasi.r             # Filter berdasarkan durasi
│   ├── 03_filter_jam.r                # Filter berdasarkan jam operasi
│   ├── 04_feature_engineering.r       # Buat features baru
│   ├── 05_imputation.r                # Fill missing values
│   ├── 06_data_cleaning.r             # Clean & remove outliers
│   ├── 07_zscore_normalisasi.r        # Normalisasi dengan z-score
│   ├── run_all.r                      # Run seluruh pipeline
│   ├── README.md
│   ├── artifacts/                     # Scaling parameters untuk de-normalisasi
│   ├── csv_outputs/                   # Output CSV per step (dikecualikan dari git)
│   └── intermediate/                  # RDS files intermediate (dikecualikan dari git)
│
├── gmm/                               # Gaussian Mixture Model Analysis
│   ├── 01_data_understanding.r        # Exploratory data analysis
│   ├── 02_gmm_fitting.r               # Fit GMM models dengan berbagai K
│   ├── 03_gmm_evaluation.r            # Evaluate & select optimal K
│   ├── 04_gmm_assignment.r            # Assign clusters & probabilities
│   ├── 05_gmm_profiling.r             # Profile setiap cluster
│   ├── run_all_gmm.r                  # Run GMM pipeline
│   ├── README.md
│   ├── hasil/                         # Output clustering (dikecualikan dari git)
│   │   ├── bic_scores.csv
│   │   ├── cluster_assignments.csv
│   │   ├── cluster_profiles.csv
│   │   ├── gmm_model.rds
│   │   └── ...
│   └── visualisasi/                   # GMM plots (dikecualikan dari git)
│       ├── viz_bic.r                  # BIC curve plot
│       ├── viz_cluster.r              # Cluster scatter plot
│       ├── viz_distribution.r         # Distribution per cluster
│       ├── viz_heatmap.r              # Cluster heatmap
│       ├── 07_feature_correlation.r
│       ├── 08_scatterplot_matrix.r
│       ├── 09_radar_chart.r
│       └── ...
│
├── arm/                               # Association Rule Mining Analysis
│   ├── 01_arm_dataset.r               # Prepare transaction format
│   ├── 02_arm_fpgrowth.r              # Mine rules dengan FP-Growth
│   ├── 03_arm_analysis.r              # Analyze & summarize rules
│   ├── run_all_arm.r                  # Run ARM pipeline
│   ├── README.md
│   ├── hasil/                         # Output rules (dikecualikan dari git)
│   │   ├── arm_rules.rds
│   │   ├── arm_rules_summary.csv
│   │   ├── top_rules.csv
│   │   ├── item_frequency.csv
│   │   └── ...
│   └── visualisasi/                   # ARM plots (dikecualikan dari git)
│       ├── viz_rules.r                # Rules network/scatter
│       ├── viz_itemfreq.r             # Item frequency plot
│       ├── viz_network.r              # Association network
│       ├── 01_rules_per_cluster_comparison.r
│       ├── 02_scatter_lift_confidence.r
│       └── ...
│
└── visualisasi/                       # Main visualization folder (jika ada)
    └── (Currently empty)
```

---

## 🚀 Quick Start

### 1. Prerequisites
- **R** (versi 3.6+)
- Required packages: `tidyverse`, `mclust`, `arules`, `igraph`, etc.

### 2. Data Preparation
```r
# Run seluruh data preparation pipeline
source("data_preparation/run_all.r")

# Output: tj180_final.csv (normalized & cleaned data)
```

### 3. GMM Clustering Analysis
```r
# Run seluruh GMM pipeline
source("gmm/run_all_gmm.r")

# Output: Cluster assignments, profiles, evaluation metrics
# Visualisasi: plots di gmm/visualisasi/
```

### 4. Association Rule Mining
```r
# Run seluruh ARM pipeline
source("arm/run_all_arm.r")

# Output: Association rules, frequent patterns
# Visualisasi: plots di arm/visualisasi/
```

---

## 📊 Dataset

**Baca**: [DATA_DICTIONARY.md](DATA_DICTIONARY.md) untuk penjelasan lengkap struktur data.

### Final Dataset: `tj180_final.csv`
- **Baris**: 168,134 observations
- **Kolom**: 6 features (normalized)
  - `z_tapIn_hour` - Jam tap-in (z-score normalized)
  - `z_duration_minutes` - Durasi perjalanan (z-score normalized)
  - `z_n_trips` - Jumlah trips per hari (z-score normalized)
  - `z_n_days_month` - Hari aktif per bulan (z-score normalized)
  - `is_weekend` - Binary flag (0=weekday, 1=weekend)
  - `is_commuter` - Binary flag (0=non-commuter, 1=commuter)
- **Status**: Ready untuk GMM & ARM
- **Git**: ❌ Dikecualikan (file terlalu besar & output)

---

## 📈 Analysis Methods

### Gaussian Mixture Model (GMM)

**Tujuan**: Segmentasi pengguna berdasarkan behavior patterns

**Metodologi**:
- Fit GMM dengan berbagai jumlah komponen (K)
- Gunakan BIC untuk menentukan optimal K
- Assign setiap observation ke cluster dengan probabilitas
- Profile setiap cluster untuk interpretasi

**Output**:
- Cluster assignments & probabilities
- Cluster profiles (mean, variability per feature)
- Evaluation metrics (BIC, silhouette, etc.)

### Association Rule Mining (ARM)

**Tujuan**: Discover frequent corridor combinations

**Metodologi**:
- Transform data ke transaction format (1 transaction = koridor dalam 1 hari)
- Apply FP-Growth algorithm untuk mining frequent itemsets
- Generate association rules dengan metrics: support, confidence, lift
- Filter rules berdasarkan thresholds

**Output**:
- Association rules dengan metrics
- Frequent itemsets
- Network visualizations

---

## 📚 File References

### Documentation
- [DATA_DICTIONARY.md](DATA_DICTIONARY.md) - Penjelasan kolom & dataset
- [data_preparation/README.md](data_preparation/README.md) - Data prep pipeline
- [gmm/README.md](gmm/README.md) - GMM methodology
- [arm/README.md](arm/README.md) - ARM methodology

### Raw Data (Git: ❌ Ignored)
```
❌ tj180.csv                    # Raw input (terlalu besar)
❌ tj180_final.csv              # Final dataset (output dari STEP 07)
❌ data_preparation/csv_outputs/  # Intermediate steps
❌ gmm/hasil/                    # GMM outputs
❌ arm/hasil/                    # ARM outputs
❌ visualisasi/                  # All plot files
```

### Source Code (Git: ✅ Tracked)
```
✅ *.r files              # All R scripts
✅ *.md files             # Documentation
✅ .gitignore             # Git ignore rules
```

---

## 🔧 Git Setup

**File `.gitignore` sudah dikonfigurasi untuk:**
- ✅ Track: R scripts, Markdown docs, git metadata
- ❌ Ignore: CSV/RDS files, outputs, temp files

**Untuk collaborators:**
1. Clone repo (tanpa data files)
2. Prepare data: `source("data_preparation/run_all.r")`
3. Run analyses: `source("gmm/run_all_gmm.r")` & `source("arm/run_all_arm.r")`
4. View visualisasi di `gmm/visualisasi/` dan `arm/visualisasi/`

---

## 📝 Notes

- **Data Privacy**: Identitas pengguna sudah di-anonymize
- **Normalisasi**: Semua features normalized dengan z-score dari original scale
- **Reproducibility**: Scaling parameters disimpan di `data_preparation/artifacts/scaling_params.rds`
- **Pipeline**: Setiap step berdiri sendiri, bisa di-run ulang tanpa re-run sebelumnya

---

## 👤 Author & Date

**Created**: February 24, 2026

---

## 📞 Questions?

Lihat dokumentasi spesifik di masing-masing folder untuk penjelasan lebih detail tentang metodologi dan hasil analisis.
