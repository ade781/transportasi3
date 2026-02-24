# ARM — Association Rule Mining

## Tujuan

Menemukan **pola asosiasi rute** dalam perjalanan penumpang TransJakarta menggunakan
algoritma **FP-Growth** (*Frequent Pattern Growth*). Setiap aturan asosiasi
berbentuk `{rute A, rute B} → {rute C}`, yang mengungkapkan kombinasi koridor
yang sering digunakan bersama oleh penumpang yang sama dalam satu hari.

---

## Latar Belakang Metodologi

### Apa itu Association Rule Mining?

ARM menemukan hubungan antar item dalam sekumpulan transaksi. Dalam konteks
TransJakarta:
- **Item** = `corridorName` (nama koridor/rute)
- **Transaksi** = semua koridor yang digunakan satu penumpang (`payCardID`)
  dalam satu hari (`date`)
- **Aturan** = `{Koridor A, B} → {Koridor C}` — penumpang yang menggunakan
  koridor A & B cenderung juga menggunakan koridor C

### Metrik Evaluasi

| Metrik       | Rumus                                | Interpretasi                               |
|--------------|--------------------------------------|--------------------------------------------|
| **Support**  | P(A ∪ B)                            | Seberapa sering itemset muncul             |
| **Confidence** | P(B\|A) = P(A ∪ B) / P(A)         | Seberapa andal aturan ini                  |
| **Lift**     | Confidence / P(B)                   | Seberapa lebih baik dari asosiasi acak     |

### Mengapa FP-Growth?

FP-Growth lebih efisien dari Apriori untuk dataset besar karena:
1. Hanya 2× scan database (bukan iteratif)
2. Menggunakan struktur FP-Tree yang compact — tidak perlu generate candidate itemsets
3. Cocok untuk data 168K trip dengan ratusan koridor unik

---

## Struktur Pipeline

```
01_arm_dataset.r     → Membangun format transaksi
02_arm_fpgrowth.r    → Mining rules dengan FP-Growth
03_arm_analysis.r    → Analisis & ringkasan rules
```

Jalankan semua sekaligus:
```powershell
Rscript arm/run_all_arm.r
```

---

## Deskripsi Step-by-Step

### STEP 01 — Pembangunan Dataset Transaksi

**File:** `01_arm_dataset.r`

Mengonversi data perjalanan mentah ke format transaksi standar ARM:

```
payCardID   | date       | corridorName (multiple per baris = 1 transaksi)
------------|------------|---------------------------------------------
ABC123      | 2023-01-02 | {Blok M - Kota, Ciledug - Blok M}
ABC123      | 2023-01-03 | {Blok M - Kota}
XYZ789      | 2023-01-02 | {Lebak Bulus - Harmoni, Tanah Abang - ...}
```

**Aturan pembangunan transaksi:**
- Satu transaksi = satu `payCardID` × satu `date`
- Items = semua `corridorName` unik dalam transaksi tersebut
- Transaksi dengan hanya 1 item dikecualikan (tidak bisa membentuk aturan)

**Output:**
- `arm/hasil/arm_dataset.csv` — transaksi dalam format panjang (transID, item)
- `arm/hasil/arm_transactions.rds` — objek `transactions` (package arules)

---

### STEP 02 — Mining Rules (FP-Growth)

**File:** `02_arm_fpgrowth.r`

Menjalankan algoritma FP-Growth dengan parameter:

| Parameter       | Nilai  | Keterangan                                            |
|-----------------|--------|-------------------------------------------------------|
| `MIN_SUPPORT`   | 0.0001 | Minimum frekuensi itemset (~10 dari 98.080 transaksi) |
| `MIN_CONFIDENCE`| 0.20   | Minimum kepercayaan aturan                            |
| `MIN_LIFT`      | 1.0    | Hanya aturan lebih baik dari acak                     |
| `MAX_LEN`       | 5      | Maksimum panjang aturan (LHS + RHS)                   |

FP-Growth diimplementasikan via package `arules` (fungsi `apriori` dengan
parameter yang kompatibel).

**Output:**
- `arm/hasil/arm_rules.rds` — semua rules yang ditemukan (objek `rules`)

---

### STEP 03 — Analisis Rules

**File:** `03_arm_analysis.r`

Menganalisis rules yang ditemukan dari 3 perspektif:

| Analisis                     | Metrik                             | Tujuan                          |
|------------------------------|------------------------------------|---------------------------------|
| **Distribusi metrik**        | Support, confidence, lift          | Memahami kualitas rules secara umum |
| **Top rules by lift**        | 10 rules dengan lift tertinggi     | Asosiasi terkuat (paling tidak terduga) |
| **Top rules by support**     | 10 rules dengan support tertinggi  | Rute paling umum                |

**Output:**
- `arm/hasil/arm_top_lift.csv` — top-10 rules berdasarkan lift
- `arm/hasil/arm_top_support.csv` — top-10 rules berdasarkan support
- `arm/hasil/arm_summary.txt` — ringkasan statistik

---

## Visualisasi

| File             | Output PNG                  | Deskripsi                                |
|------------------|-----------------------------|------------------------------------------|
| `viz_itemfreq.r` | `plot_item_frequency.png`   | 20 item (koridor) paling sering muncul   |
| `viz_rules.r`    | `plot_rules_scatter.png`    | Scatter support × confidence, warna=lift |
| `viz_network.r`  | `plot_rules_network.png`    | Graf jaringan 30 rules terbaik (lift)    |

Jalankan semua visualisasi:
```powershell
Set-Location "c:\...\transportasi3"
Get-ChildItem arm/visualisasi/*.r | ForEach-Object { Rscript $_.FullName }
```

---

## Struktur File

```
arm/
├── 01_arm_dataset.r         ← STEP 01: Membangun transaksi
├── 02_arm_fpgrowth.r        ← STEP 02: FP-Growth mining
├── 03_arm_analysis.r        ← STEP 03: Analisis hasil
├── run_all_arm.r            ← Jalankan semua step
├── README.md                ← Dokumentasi ini
├── alur_penelitian.md       ← Diagram alur + tabel transformasi
├── hasil/
│   ├── arm_dataset.csv      ← Output STEP 01
│   ├── arm_transactions.rds ← Output STEP 01
│   ├── arm_rules.rds        ← Output STEP 02
│   ├── arm_top_lift.csv     ← Output STEP 03
│   ├── arm_top_support.csv  ← Output STEP 03
│   └── arm_summary.txt      ← Output STEP 03
└── visualisasi/
    ├── viz_itemfreq.r
    ├── viz_rules.r
    ├── viz_network.r
    ├── plot_item_frequency.png
    ├── plot_rules_scatter.png
    └── plot_rules_network.png
```

---

## Hasil

### Statistik Rules

| Metrik        | Min    | Median | Max     | Rata-rata |
|---------------|--------|--------|---------|-----------|
| Support       | 0.0001 | 0.0002 | 0.0006  | 0.0002    |
| Confidence    | 0.20   | 0.931  | 1.000   | 0.853     |
| Lift          | 171.7  | 165.9  | 296.3   | 181.0     |

Total rules: **132 rules**

### Interpretasi

- **Lift rata-rata ~165** berarti asosiasi rute tersebut terjadi 165× lebih
  sering dari yang diharapkan secara acak — menunjukkan pola yang sangat kuat.
- **Confidence median 0.93** berarti 93% transaksi yang mengandung LHS juga
  mengandung RHS.
- Rules dengan support kecil (0.0001–0.0006) adalah wajar untuk data dengan
  ratusan koridor unik — setiap kombinasi koridor spesifik memang jarang,
  tetapi asosiasi di antaranya sangat kuat.

---

## Dependensi R

```r
library(arules)    # Transactions + association rules mining
library(arulesViz) # Visualisasi rules (network, scatter)
library(dplyr)     # Manipulasi data
library(readr)     # Baca/tulis CSV
library(tidyr)     # Pivot tabel
library(ggplot2)   # Visualisasi
library(igraph)    # Graf jaringan (untuk viz_network)
```

Instalasi:
```r
install.packages(c("arules","arulesViz","dplyr","readr","tidyr","ggplot2","igraph"))
```
