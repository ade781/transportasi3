# ALUR DATA PREPARATION — BAB 3.3 SKRIPSI
# Sektor: Pra-Pemrosesan dan Rekayasa Fitur (CRISP-DM: Data Understanding → Data Preparation)
# File ini untuk referensi skripsi dan dapat direvisi oleh AI lain.

---

## KONTEKS PENELITIAN

- Tujuan akhir: Segmentasi penumpang TransJakarta menggunakan Gaussian Mixture Model (GMM)
- Data sumber: tj180.csv — data transaksi tap-in/tap-out kartu (189.500 record, April 2023)
- Output: tj180_final.csv — dataset numerik bersih, siap untuk GMM (177.131 record, 10 fitur)
- Implementasi: R, sequential pipeline (Step 1–10)

---

## RINGKASAN ALUR (OVERVIEW)

```
tj180.csv
   │
   ├─[STEP 1]─ Format & Parse Datetime
   │               tapInTime/tapOutTime (string) → datetime terstruktur
   │               + tambah 4 kolom: tapInDate, tapInTime_24h, tapOutDate, tapOutTime_24h
   │               Output: tj180_step1.csv (189.500 × 24)
   │
   ├─[STEP 2]─ Impute corridorName
   │               13.528 nilai kosong (7,14%) → imputed via mode per tapInStops
   │               Sisa tidak bisa diisi: 64 record (0,03%)
   │               Output: tj180_step2.csv (189.500 × 24)
   │
   ├─[STEP 3]─ Impute corridorID
   │               6.980 nilai kosong (3,68%) → imputed via mode per corridorName
   │               Sisa tidak bisa diisi: 25 record (0,01%)
   │               Output: tj180_step3.csv (189.500 × 24)
   │
   ├─[STEP 4]─ Drop Incomplete Transactions
   │               Drop baris yang tidak memiliki tapOutStops (transaksi batal/tidak lengkap)
   │               Dropped: 12.369 record (6,53%)
   │               Output: tj180_cleaned.csv (177.131 × 24)
   │
   ├─[STEP 5]─ Rekayasa Fitur Temporal & Durasi
   │               + hour_category: Pagi (05–09), Siang (09–14), Sore (14–18), Malam (18–22)
   │               + trip_duration_min: durasi perjalanan dalam menit (hanya same-day trips)
   │               + weekday: hari dalam seminggu (Monday–Sunday)
   │               + day_type: Weekday / Weekend (diturunkan dari weekday)
   │               Output: tj180_cleaned.csv diperbarui (177.131 × 28)
   │
   ├─[STEP 6]─ Feature Selection (Column Dropping)
   │               Drop 16 kolom yang tidak relevan untuk modeling:
   │               - PII: transID, payCardID, payCardName, payCardBirthDate
   │               - Stop codes (sudah ada nama): tapInStops, tapOutStops
   │               - Sequence: stopStartSeq, stopEndSeq
   │               - Koordinat: tapInStopsLat/Lon, tapOutStopsLat/Lon
   │               - Raw datetime (sudah diekstrak): tapInDate, tapInTime_24h, tapOutDate, tapOutTime_24h
   │               Tersisa: 12 kolom
   │               Output: tj180_dropped.csv (177.131 × 12)
   │
   ├─[STEP 7]─ Encoding Fitur Kategorikal → Numerik
   │               9 kolom diubah ke numerik:
   │               - payCardSex       : Binary   | M=0, F=1
   │               - day_type         : Binary   | Weekday=0, Weekend=1
   │               - hour_category    : Ordinal  | Pagi=1, Siang=2, Sore=3, Malam=4
   │               - weekday          : Ordinal  | Monday=1, ..., Sunday=7
   │               - payCardBank      : Label    | 6 bank, urutan alfabet
   │               - corridorName     : Label    | 216 koridor, urutan alfabet
   │               - direction        : Label    | 2 arah
   │               - tapInStopsName   : Label    | 5.221 halte, urutan alfabet
   │               - tapOutStopsName  : Label    | 4.481 halte, urutan alfabet
   │               3 kolom numeric (tidak diubah): payAmount, trip_duration_min, corridorID
   │               Output: tj180_encoded.csv (177.131 × 12)
   │
   ├─[STEP 8]─ Outlier Handling
   │               - Imputasi NA tersisa: mode per kolom
   │               - trip_duration_min: IQR capping (Q1−1.5IQR s/d Q3+1.5IQR)
   │                   Capped low: 1.306 records → min = 21 menit
   │                   Capped high: 1.419 records → max = 119 menit
   │               - payAmount: IQR capping (tidak ada perubahan — distribusi ok)
   │               Output: tj180_no_outlier.csv (177.131 × 12)
   │
   ├─[STEP 9]─ Feature Scaling (Min-Max Normalization)
   │               Semua 12 fitur dinormalisasi ke rentang [0, 1]
   │               Formula: x_scaled = (x − min) / (max − min)
   │               Output: tj180_scaled.csv (177.131 × 12)
   │
   └─[STEP 10]─ Save Artifacts & Final Dataset
                   - tj180_final.csv (final modeling dataset)
                   - encoding_maps.rds (peta encoding tiap kolom kategorikal)
                   - scaling_params.rds (min/max per fitur untuk inverse transform)
                   - pipeline_metadata.rds/txt (dokumentasi eksekusi)
                   Output: tj180_final.csv (177.131 × 12) ✓ SIAP GMM
```

---

## DETAIL FITUR FINAL (tj180_final.csv)

Berikut 12 fitur yang masuk ke model GMM beserta justifikasi:

| No | Kolom | Tipe Asal | Encoding | Rentang Setelah Scale | Relevansi | Status |
|----|-------|-----------|----------|-----------------------|-----------|--------|
| 1  | corridorID | numeric/karakter | as.numeric (langsung) | [0, 1] | Identifikasi rute | ⚠️ REDUNDAN dengan corridorName |
| 2  | corridorName_encoded | kategorikal (216 nilai) | Label (alfabet) | [0, 1] | Identifikasi rute | ✓ PAKAI |
| 3  | direction_encoded | kategorikal (2 nilai) | Label (0/1) | [0, 1] | Arah perjalanan | ⚠️ AMBIGU (0/1 tanpa konteks fixed) |
| 4  | tapInStopsName_encoded | kategorikal (5.221 nilai) | Label (alfabet) | [0, 1] | Halte naik | ✓ PAKAI |
| 5  | tapOutStopsName_encoded | kategorikal (4.481 nilai) | Label (alfabet) | [0, 1] | Halte turun | ✓ PAKAI |
| 6  | payCardBank_encoded | kategorikal (6 nilai) | Label (alfabet) | [0, 1] | Bank penerbit kartu | ✓ PAKAI |
| 7  | payCardSex_encoded | kategorikal (2 nilai) | Binary (M=0, F=1) | [0, 1] | Jenis kelamin | ✓ PAKAI |
| 8  | payAmount | numerik (kontinu) | Min-Max saja | [0, 1] | Nominal tarif | ✓ PAKAI |
| 9  | hour_category_encoded | ordinal (4 nilai) | Ordinal (1–4) | [0, 1] | Kategori waktu tap-in | ✓ PAKAI |
| 10 | weekday_encoded | ordinal (7 nilai) | Ordinal (1–7) | [0, 1] | Hari dalam seminggu | ✓ PAKAI |
| 11 | day_type_encoded | kategorikal (2 nilai) | Binary (0/1) | [0, 1] | Weekday/Weekend | ⚠️ REDUNDAN dengan weekday |
| 12 | trip_duration_min | numerik (kontinu) | IQR cap + Min-Max | [0, 1] | Durasi perjalanan | ✓ PAKAI |

---

## CATATAN REDUNDANSI (PERLU EVALUASI SEBELUM GMM)

**Masalah 1 — corridorID vs corridorName_encoded:**
- `corridorID` (mis. "5", "B13", "JAK.28") memiliki banyak format tidak konsisten (mix angka dan huruf)
- `corridorName_encoded` mewakili informasi yang sama dengan lebih konsisten
- **Rekomendasi: DROP corridorID, pakai corridorName_encoded saja**

**Masalah 2 — weekday_encoded vs day_type_encoded:**
- `day_type` sepenuhnya diturunkan dari `weekday`: Monday–Friday = Weekday, Saturday–Sunday = Weekend
- Jika `weekday` sudah ada, `day_type` tidak memberi informasi baru (linear dependency)
- **Rekomendasi: DROP day_type_encoded, pakai weekday_encoded saja**

**Masalah 3 — direction_encoded:**
- Nilai 0/1 arah perjalanan pada sebuah koridor bisa bermakna "pergi" vs "pulang" 
- Namun tanpa referensi halte terminal tetap, maknanya tidak dapat diinterpretasikan secara konsisten lintas koridor berbeda
- Potensi berguna jika dikombinasikan dengan koridor + halte (tapi GMM tidak menangkap interaksi seperti ini)
- **Rekomendasi: BISA drop, atau pertahankan dengan catatan interpretasi terbatas**

**Implikasi:**
- Jika 3 permasalahan di atas diimplementasikan, jumlah fitur final: **9 fitur** (bukan 12)
- Dataset lebih bersih, tidak ada multikolinearitas implisit, GMM lebih interpretable

---

## RINGKASAN STATISTIK TRANSFORMASI DATA

| Tahap | Records | Kolom | Keterangan |
|-------|---------|-------|------------|
| Raw (tj180.csv) | 189.500 | 22 | Data asli dari Kaggle |
| Setelah Step 1 | 189.500 | 24 | +4 kolom datetime |
| Setelah Step 2 | 189.500 | 24 | corridorName diimputasi |
| Setelah Step 3 | 189.500 | 24 | corridorID diimputasi |
| Setelah Step 4 | 177.131 | 24 | Drop 12.369 transaksi tidak lengkap |
| Setelah Step 5 | 177.131 | 28 | +4 kolom fitur temporal |
| Setelah Step 6 | 177.131 | 12 | Drop 16 kolom tidak relevan |
| Setelah Step 7 | 177.131 | 12 | Encoding kategorikal → numerik |
| Setelah Step 8 | 177.131 | 12 | Outlier di-cap (IQR) |
| Setelah Step 9 | 177.131 | 12 | Scaling [0, 1] |
| Final (Step 10) | 177.131 | 12 | Siap GMM |

**Retensi data: 93,47%** (hanya drop record tapOut kosong)

---

## KETERANGAN UNTUK REVISI

File ini ditulis sebagai referensi untuk penulisan Bab 3.3 skripsi.
Yang perlu diputuskan sebelum finalisasi:

1. **Apakah DROP corridorID?** (rekomendasi: ya, redundan)
2. **Apakah DROP day_type_encoded?** (rekomendasi: ya, redundan)
3. **Apakah DROP direction_encoded?** (rekomendasi: diskusikan)
4. Jika ada fitur yang di-drop, step_6_feature_dropping.r perlu diupdate
5. Jumlah fitur final harus konsisten dengan yang dilaporkan di Tabel 3.1 skripsi
