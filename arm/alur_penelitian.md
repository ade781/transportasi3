# Alur Penelitian — ARM (Association Rule Mining)

## Gambaran Umum

```
INPUT
──────────────────────────────────────────────────
  data_preparation/csv_outputs/data_clean.csv
  (168.132 baris × 20 kolom)
  payCardID | date | corridorName | ... (20 kolom)
──────────────────────────────────────────────────

         │
         ▼

┌─────────────────────────────────────────────────┐
│  STEP 01 — PEMBANGUNAN DATASET TRANSAKSI        │
│  01_arm_dataset.r                               │
│                                                 │
│  • Group by payCardID + date                   │
│  • Kumpulkan corridorName unik per grup         │
│  • Filter: hanya transaksi dengan 2+ item       │
│  • Konversi ke objek transactions (arules)      │
└─────────────────────────────────────────────────┘
         │
         │  Output: arm_dataset.csv, arm_transactions.rds
         │  98.080 transaksi, ~500 item unik
         ▼

┌─────────────────────────────────────────────────┐
│  STEP 02 — FP-GROWTH MINING                     │
│  02_arm_fpgrowth.r                              │
│                                                 │
│  Parameter:                                     │
│    minSupport   = 0.0001                        │
│    minConfidence = 0.20                         │
│    minLift      = 1.0                           │
│    maxLength    = 5                             │
│                                                 │
│  → Hasilkan semua aturan yang memenuhi syarat   │
└─────────────────────────────────────────────────┘
         │
         │  Output: arm_rules.rds
         │  132 rules ditemukan
         ▼

┌─────────────────────────────────────────────────┐
│  STEP 03 — ANALISIS RULES                       │
│  03_arm_analysis.r                              │
│                                                 │
│  • Distribusi support, confidence, lift         │
│  • Top-10 rules by lift (asosiasi terkuat)      │
│  • Top-10 rules by support (rute paling umum)   │
│  • Ringkasan statistik                          │
└─────────────────────────────────────────────────┘
         │
         │  Output: arm_top_lift.csv, arm_top_support.csv, arm_summary.txt
         ▼

OUTPUT AKHIR
──────────────────────────────────────────────────
  arm_rules.rds — 132 association rules
  arm_top_lift.csv — top-10 rules (lift tertinggi)
  Lift max: 296.3 | Confidence median: 0.93
──────────────────────────────────────────────────
```

---

## Transformasi Data per Step

### STEP 01 — Dari Trip ke Transaksi

**Sebelum (data_clean.csv):**

```
payCardID | date       | corridorName                  | ... (19 kolom lain)
----------|------------|-------------------------------|--------------------
AAA111    | 2023-01-02 | Blok M - Kota                 | ...
AAA111    | 2023-01-02 | Ciledug - Blok M              | ...
AAA111    | 2023-01-03 | Blok M - Kota                 | ...
BBB222    | 2023-01-02 | Lebak Bulus - Harmoni         | ...
```

168.132 baris individual trips

**Sesudah (arm_dataset format):**

```
transID       | item
--------------|-------------------------------
AAA111_20230102 | Blok M - Kota
AAA111_20230102 | Ciledug - Blok M
AAA111_20230103 | (disingkirkan — 1 item saja)
BBB222_20230102 | Lebak Bulus - Harmoni
```

→ 98.080 transaksi multi-item tersimpan ke `arm_transactions.rds`

**Statistik transaksi:**

| Ukuran (items/transaksi) | Jumlah | Persentase |
|--------------------------|--------|------------|
| 1 item (disingkirkan)    | ~70K   | ~42%       |
| 2 item                   | ~20K   | ~20%       |
| 3+ item                  | ~8K    | ~8%        |

---

### STEP 02 — FP-Growth: Parameter & Pengaruhnya

```
minSupport = 0.0001
│
├─ Artinya: itemset harus muncul di ≥ 0.01% transaksi
│           = ≥ 10 dari 98.080 transaksi
│
└─ Dipilih kecil karena: kombinasi koridor spesifik
   secara alami memiliki support rendah (ratusan item)

minConfidence = 0.20
│
├─ Artinya: P(RHS | LHS) ≥ 20%
│
└─ Dipilih sedang — tidak terlalu ketat agar rules
   beragam, tetapi masih bermakna

minLift = 1.0
│
├─ Artinya: hanya aturan yang lebih baik dari asosiasi acak
│
└─ Hampir semua rules yang lolos support+confidence
   sudah memiliki lift >> 1 (median lift = 165)
```

---

### STEP 03 — Rules yang Ditemukan

**Distribusi metrik kualitas:**

```
Support          Confidence         Lift
─────────────   ────────────      ──────────
  Min: 0.0001     Min: 0.20        Min:  34.4
  Med: 0.0002     Med: 0.93        Med: 165.9
  Max: 0.0006     Max: 1.00        Max: 296.3
  
                    89 rules       
                  confidence=1.0   
                  (confidence sempurna!)
```

**Top-3 Rules berdasarkan Lift:**

| Rank | LHS                                    | RHS                          | Lift   |
|------|----------------------------------------|------------------------------|--------|
| 1    | {Grogol - Pos Pengumben, Pondok Kelapa - BKN} | {Bulak Turi - Tanjung Priok} | 296.3  |
| 2    | {Cibubur Junction - Blok M, Harapan Indah - ASMI} | {Term. Kampung Melayu - Term. Klender} | 275.5  |
| 3    | {PGC 2 - Tanjung Priok, Pulo Gadung 2 - Tosari} | {Roxy - Benhil} | 243.4 |

**Interpretasi lift = 296:**
Penumpang yang menggunakan rute {Grogol-Pos Pengumben} DAN {Pondok Kelapa-BKN}
dalam satu hari memiliki probabilitas 296× lebih tinggi untuk juga menggunakan
rute {Bulak Turi-Tanjung Priok} dibandingkan penumpang acak — pola yang sangat
khas (kemungkinan rute harian yang tetap).

---

## Struktur FP-Tree (Ilustrasi)

```
ROOT
├── {Blok M - Kota}: 1.234
│   ├── {Ciledug - Blok M}: 456
│   │   └── {Tanah Abang – Kel. Lama}: 123
│   └── {Harmoni - Grogol}: 321
├── {Lebak Bulus - Harmoni}: 987
│   └── {Blok M - Kota}: 654
...
```

FP-Tree memungkinkan mining frequent patterns tanpa scan dataset berulang —
cukup traverse tree yang sudah terkompresi.

---

## Pola yang Ditemukan

### Pola Umum (Support Tinggi)

Rules dengan support tertinggi cenderung melibatkan koridor-koridor besar seperti:
- Blok M - Kota (koridor utama Transjakarta)
- Lebak Bulus - Harmoni / Tendean
- Pulogadung - Blok M

Ini mencerminkan rute komuter utama yang digunakan oleh banyak penumpang berbeda.

### Pola Kuat (Lift Tinggi)

Rules dengan lift tinggi (>200) cenderung melibatkan kombinasi koridor yang
sangat spesifik — menunjukkan **pola perjalanan rutin** individu yang sama.
Contoh: kombinasi 3 koridor suburban yang membentuk "jalur harian" tertentu.

---

## Catatan Parameter

### Mengapa minSupport = 0.0001?

Support sangat kecil disengaja karena:
1. Ada ~500 koridor unik — kombinasi pasangan = C(500,2) = 124.750 kemungkinan
2. Setiap kombinasi spesifik secara alami memiliki support kecil
3. Dengan minSupport=0.0001, diperoleh rules yang bermakna tanpa
   kehilangan pola-pola spesifik yang penting

Percobaan dengan minSupport=0.001 menghasilkan 0 rules (terlalu ketat).

### Mengapa minConfidence = 0.20?

Dengan lift yang sangat tinggi (median 165), confidence 20% sudah cukup
untuk mengidentifikasi asosiasi yang bermakna. Menaikkan confidence ke 0.50+
hanya akan mengurangi jumlah rules tanpa menambah insight baru yang signifikan.
