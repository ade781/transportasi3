# ARM Analysis -- Association Rule Mining (FP-Growth)
## Analisis Pola Asosiasi Perjalanan Penumpang TransJakarta

Modul **Association Rule Mining (ARM)** menggunakan algoritma **FP-Growth** (via `eclat` + `ruleInduction`) untuk menemukan pola asosiasi antara atribut perjalanan penumpang TransJakarta dan segmen GMM.

---

## 1. Tujuan

Menemukan **pola asosiasi** (rules) yang menghubungkan:
- **Waktu keberangkatan** (periode jam)
- **Waktu kedatangan** (periode jam)
- **Durasi perjalanan** (kategori)
- **Tipe hari** (weekday/weekend)
- **Segmen GMM** (cluster hasil clustering)

Contoh rule: *"Jika penumpang berangkat Subuh (05-07) dengan durasi Lama (90-120m), maka termasuk Cluster 7"* (confidence=100%, lift=16.08)

---

## 2. Diagram Alur ARM

```
┌──────────────────────────────────────────────────────────────────┐
│  INPUT 1: data_preparation/csv_outputs/step6.csv                │
│  162,719 rows x 7 cols (raw features + identifiers)             │
│  ├── transID, payCardID, corridorID, tapInDate                  │
│  └── tapIn_hour, tapOut_hour, duration_minutes                  │
├──────────────────────────────────────────────────────────────────┤
│  INPUT 2: gmm/gmm_dataset.csv                                  │
│  162,719 rows x 4 cols (cluster assignments)                    │
│  └── cluster (1-15)                                             │
└─────────────────────────┬────────────────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 1: Merge Data                         │
         │  Gabungkan step6 (raw) + cluster GMM        │
         │  162,719 rows x 8 cols                      │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 2: Diskritisasi (Binning)             │
         │                                             │
         │  tapIn_hour  -> waktu_berangkat (6 bin)     │
         │  tapOut_hour -> waktu_tiba (6 bin)          │
         │  duration    -> kategori_durasi (5 bin)     │
         │  tapInDate   -> tipe_hari (2 bin)           │
         │  cluster     -> segmen_gmm (15 label)       │
         │                                             │
         │  Total items: 34                            │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 3: Konversi ke Transaksi              │
         │                                             │
         │  Format: 162,719 transactions x 34 items    │
         │  Setiap transaksi = 5 items (1 per atribut) │
         │  Objek: arules::transactions                │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 4: Mining Frequent Itemsets            │
         │  (eclat -- equivalent to FP-Growth)         │
         │                                             │
         │  min_support  : 0.02 (2%)                   │
         │  min_length   : 2 items                     │
         │  max_length   : 4 items                     │
         │                                             │
         │  Result: 379 frequent itemsets              │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 5: Rule Induction                     │
         │                                             │
         │  min_confidence: 0.50 (50%)                 │
         │  Redundant rules removed                    │
         │                                             │
         │  Result: 287 rules                          │
         │  - Rules with lift > 1: 277                 │
         │  - Lift range: 0.86 -- 21.79               │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 6: Save Results                       │
         │                                             │
         │  arm_transactions.rds  -- transaksi         │
         │  arm_rules.rds         -- rules object      │
         │  arm_rules.csv         -- rules tabel       │
         │  arm_dataset.csv       -- data diskritisasi  │
         │  arm_summary.txt       -- ringkasan         │
         └────────────────┬────────────────────────────┘
                          │
         ┌────────────────▼────────────────────────────┐
         │  STEP 7: Visualization (PDF 4 halaman)      │
         │                                             │
         │  Page 1: Support vs Confidence scatter      │
         │  Page 2: Top 15 rules by lift (bar chart)   │
         │  Page 3: Item frequency distribution        │
         │  Page 4: Support vs Lift by rule length     │
         └─────────────────────────────────────────────┘
```

### Diagram Diskritisasi

```
  FITUR KONTINU             OPERASI              ITEM KATEGORIKAL
  ──────────────────────────────────────────────────────────────────

  tapIn_hour (5-22)   ──→  cut() 6 bin  ──→  waktu_berangkat=
                               │               ├─ Subuh(05-07)     26.4%
                               │               ├─ PagiRush(07-09)  16.4%
                               │               ├─ Pagi(09-12)      10.0%
                               │               ├─ Siang(12-15)      2.5%
                               │               ├─ SoreRush(15-18)  26.6%
                               │               └─ Malam(18-22)     18.1%

  tapOut_hour (5-22)  ──→  cut() 6 bin  ──→  waktu_tiba=
                               │               ├─ TibaSubuh(05-07)     13.3%
                               │               ├─ TibaPagiRush(07-09)  19.9%
                               │               ├─ TibaPagi(09-12)      18.4%
                               │               ├─ TibaSiang(12-15)      2.9%
                               │               ├─ TibaSoreRush(15-18)   7.8%
                               │               └─ TibaMalam(18-22)     37.6%

  duration_min (15-180) ──→  cut() 5 bin ──→  kategori_durasi=
                               │               ├─ Singkat(<30m)      9.2%
                               │               ├─ Sedang(30-60m)    31.6%
                               │               ├─ Normal(60-90m)    30.4%
                               │               ├─ Lama(90-120m)     28.6%
                               │               └─ SangatLama(>120m)  0.3%

  tapInDate           ──→  weekday()    ──→  tipe_hari=
                               │               ├─ Weekday  90.0%
                               │               └─ Weekend  10.0%

  cluster (1-15)      ──→  paste0()     ──→  segmen_gmm=
                                               ├─ Cluster_1  ... Cluster_15
                                               └─ (15 label)
```

---

## 3. Metodologi ARM

### 3.1 FP-Growth Algorithm

FP-Growth (Frequent Pattern Growth) menemukan frequent itemsets **tanpa** candidate generation:
1. **Build FP-Tree:** Kompres database transaksi menjadi tree structure
2. **Mine patterns:** Extract frequent patterns dari FP-Tree secara recursive
3. **Advantage:** Jauh lebih efisien dari Apriori untuk dataset besar

> Dalam R, `eclat()` dari package `arules` menggunakan pendekatan **Equivalence Class Transformation** yang secara konseptual setara dengan FP-Growth (depth-first mining tanpa candidate generation).

### 3.2 Association Rules

Sebuah rule $A \Rightarrow B$ dievaluasi dengan 3 metrik:

$$\text{Support}(A \Rightarrow B) = \frac{|A \cup B|}{N}$$

$$\text{Confidence}(A \Rightarrow B) = \frac{|A \cup B|}{|A|}$$

$$\text{Lift}(A \Rightarrow B) = \frac{\text{Confidence}(A \Rightarrow B)}{\text{Support}(B)}$$

- **Support:** Seberapa sering rule muncul di dataset
- **Confidence:** Seberapa sering rule benar (probabilitas kondisional)
- **Lift > 1:** Item positively associated (muncul bersama lebih sering dari random)

### 3.3 Parameter Mining

| Parameter | Nilai | Justifikasi |
|-----------|-------|-------------|
| `min_support` | 0.02 (2%) | ~3,254 transaksi minimum; cukup representatif |
| `min_confidence` | 0.50 (50%) | Rule harus benar minimal setengah kali |
| `min_length` | 2 | Minimal 2 item per rule |
| `max_length` | 4 | Menjaga interpretabilitas |

---

## 4. Hasil ARM

### Ringkasan

| Metrik | Nilai |
|--------|-------|
| Transactions | 162,719 |
| Items | 34 |
| Frequent Itemsets | 379 |
| Total Rules | 287 |
| Rules (lift > 1) | 277 |
| Max Lift | 21.79 |
| Max Confidence | 100% |

### Top 10 Rules (by Lift)

| # | Rule | Support | Confidence | Lift |
|---|------|---------|------------|------|
| 1 | {Siang(12-15)} => {Cluster_12} | 0.025 | 1.000 | 21.79 |
| 2 | {Cluster_12} => {Siang(12-15)} | 0.025 | 0.547 | 21.79 |
| 3 | {Cluster_12} => {TibaSiang(12-15)} | 0.029 | 0.624 | 21.55 |
| 4 | {TibaSiang(12-15)} => {Cluster_12} | 0.029 | 0.989 | 21.55 |
| 5 | {Pagi(09-12),TibaPagi(09-12),Lama(90-120m)} => {Cluster_3} | 0.025 | 1.000 | 16.70 |
| 6 | {TibaPagiRush(07-09),Lama(90-120m)} => {Cluster_7} | 0.033 | 1.000 | 16.09 |
| 7 | {Subuh(05-07),Lama(90-120m),Weekday} => {Cluster_7} | 0.024 | 1.000 | 16.08 |
| 8 | {Subuh(05-07),Lama(90-120m)} => {Cluster_7} | 0.027 | 1.000 | 16.08 |
| 9 | {Pagi(09-12),Sedang(30-60m),Weekday} => {Cluster_1} | 0.020 | 0.834 | 16.04 |
| 10 | {Pagi(09-12),Lama(90-120m),Weekday} => {Cluster_3} | 0.023 | 0.935 | 15.61 |

### Interpretasi Pola Utama

1. **Cluster 12 = Segmen Siang Hari**
   - Penumpang berangkat & tiba siang (12-15) hampir pasti Cluster 12
   - Pola: traveler non-commuter, kegiatan tengah hari

2. **Cluster 7 = Commuter Pagi Jarak Jauh**
   - Berangkat Subuh (05-07), durasi Lama (90-120m)
   - Confidence 100% -- sangat konsisten

3. **Cluster 3 = Pagi Menengah Jarak Jauh**
   - Berangkat Pagi (09-12), durasi Lama -- pekerja shift kedua

4. **Cluster 1 = Pagi Menengah Jarak Dekat**
   - Berangkat Pagi (09-12), durasi Sedang (30-60m) -- errand/non-commute

---

## 5. Struktur File

```
arm/
├── arm_fpgrowth.r          <- Script utama (Rscript arm/arm_fpgrowth.r)
├── arm_transactions.rds    <- Objek transaksi arules
├── arm_rules.rds           <- Objek rules arules
├── arm_rules.csv           <- 287 rules (tabel: rules, support, confidence, lift)
├── arm_dataset.csv         <- 162,719 rows: raw + discretized + cluster
├── arm_summary.txt         <- Ringkasan analisis (human-readable)
├── arm_visualization.pdf   <- 4 halaman visualisasi
└── README.md               <- Dokumentasi ini
```

---

## 6. Eksekusi

```bash
# Dari project root (transportasi3/)
Rscript arm/arm_fpgrowth.r
```

### Dependensi
- R >= 4.5.1
- Packages: `readr`, `dplyr`, `arules`, `arulesViz`, `ggplot2`

### Prasyarat
1. Data preparation pipeline sudah dijalankan (`Rscript data_preparation/run_all.r`)
2. GMM analysis sudah dijalankan (`Rscript gmm/gmm_analysis.r`)
3. File yang dibutuhkan:
   - `data_preparation/csv_outputs/step6.csv`
   - `gmm/gmm_dataset.csv`

---

## 7. Catatan untuk Skripsi

- **BAB III (Metodologi):** Diagram alur ARM, penjelasan FP-Growth, skema diskritisasi
- **BAB IV (Hasil):** Tabel rules, interpretasi pola, metrik evaluasi
- **Koneksi GMM-ARM:** Cluster GMM menjadi salah satu item dalam transaksi ARM, sehingga rules mengungkap **mengapa** penumpang masuk cluster tertentu
- **Justifikasi min_support=2%:** Dataset besar (162K), support 2% = ~3,254 transaksi -- sudah representatif secara statistik
- **eclat vs Apriori:** eclat (depth-first) lebih efisien untuk dataset besar; secara konseptual setara dengan FP-Growth

---

**Version:** 1.0
**Last Updated:** February 2026
**Input:** step6.csv + gmm_dataset.csv
**Output:** 287 association rules dengan lift hingga 21.79
