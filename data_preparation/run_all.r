# ===================================================================
# DATA PREPARATION PIPELINE (REVISI)
# ===================================================================
#
# Business Understanding:
#   TransJakarta = bus rapid transit Jakarta.
#   Penumpang tap-in saat naik, tap-out saat turun.
#   Banyak penumpang commuter (pergi-pulang, 2 trip/hari).
#   Pola waktu bisa identifikasi: pelajar, pekerja, leisure, dll.
#
# Fitur untuk GMM (5 fitur):
#   1. tapIn_hour       - jam berangkat (desimal, Z-scored)
#   2. tapOut_hour      - jam tiba/turun (desimal, Z-scored)
#   3. duration_minutes - durasi perjalanan (menit, Z-scored)
#   4. is_weekend       - 0 = weekday, 1 = weekend
#   5. is_commuter      - 1 = kartu tap 2x di hari yg sama (pergi-pulang)
#
# Kolom "direction" TIDAK dipakai.
#
# Output:
#   - data_preparation/csv_outputs/data_clean.csv  (semua kolom bersih)
#   - tj180_final.csv  (5 fitur siap GMM)
# ===================================================================

library(readr)
library(dplyr, warn.conflicts = FALSE)

cat("\n")
cat(strrep("=", 60), "\n")
cat("DATA PREPARATION PIPELINE (REVISI)\n")
cat(strrep("=", 60), "\n\n")

# --- LOAD ---
raw <- read_csv("tj180.csv", show_col_types = FALSE)
cat("Raw data:", nrow(raw), "baris x", ncol(raw), "kolom\n\n")

# ============================================================
# STEP 1: Parse datetime
# ============================================================
cat("--- Step 1: Parse datetime ---\n")
raw$tapIn_dt  <- as.POSIXct(raw$tapInTime,  format = "%m/%d/%Y %H:%M")
raw$tapOut_dt <- as.POSIXct(raw$tapOutTime, format = "%m/%d/%Y %H:%M")
raw$date      <- as.Date(raw$tapIn_dt)

raw$tapIn_hour  <- as.numeric(format(raw$tapIn_dt, "%H")) +
                   as.numeric(format(raw$tapIn_dt, "%M")) / 60
raw$tapOut_hour <- as.numeric(format(raw$tapOut_dt, "%H")) +
                   as.numeric(format(raw$tapOut_dt, "%M")) / 60

cat("  tapIn  parsed:", sum(!is.na(raw$tapIn_dt)), "\n")
cat("  tapOut parsed:", sum(!is.na(raw$tapOut_dt)), "\n")

# ============================================================
# STEP 2: Drop trip yang tidak lengkap (tap-out kosong)
# ============================================================
cat("\n--- Step 2: Drop trip tidak lengkap ---\n")
cat("  Tap-out kosong:", sum(is.na(raw$tapOutTime)), "\n")
df <- raw %>% filter(!is.na(tapOut_dt))
cat("  Setelah drop:", nrow(df), "baris\n")

# ============================================================
# STEP 3: Hitung durasi, buang yang tidak wajar
# ============================================================
cat("\n--- Step 3: Hitung durasi ---\n")
df$duration_minutes <- as.numeric(
  difftime(df$tapOut_dt, df$tapIn_dt, units = "mins")
)
cat("  Range awal:", round(min(df$duration_minutes), 1), "-",
    round(max(df$duration_minutes), 1), "menit\n")

# Buang durasi <= 0 atau > 180 menit
before_dur <- nrow(df)
df <- df %>% filter(duration_minutes > 0, duration_minutes <= 180)
cat("  Dibuang (durasi tidak wajar):", before_dur - nrow(df), "\n")
cat("  Setelah filter:", nrow(df), "baris\n")

# ============================================================
# STEP 4: Filter jam operasional (05:00 - 22:00)
# ============================================================
cat("\n--- Step 4: Filter jam operasional ---\n")
before_hour <- nrow(df)
df <- df %>% filter(
  tapIn_hour >= 5, tapIn_hour <= 22,
  tapOut_hour >= 5, tapOut_hour <= 22
)
cat("  Dibuang (di luar jam operasional):", before_hour - nrow(df), "\n")
cat("  Setelah filter:", nrow(df), "baris\n")

# ============================================================
# STEP 5: Feature engineering
# ============================================================
cat("\n--- Step 5: Feature engineering ---\n")

# is_weekend: 0 = weekday (Sen-Jum), 1 = weekend (Sab-Min)
df$day_of_week <- as.integer(format(df$date, "%u"))
df$is_weekend  <- ifelse(df$day_of_week >= 6, 1L, 0L)
cat("  is_weekend -> weekday:", sum(df$is_weekend == 0),
    "| weekend:", sum(df$is_weekend == 1), "\n")

# is_commuter: kartu ini punya tepat 2 trip di hari yg sama?
# 2 trip/hari = pola pergi-pulang (commuter)
trips_per_day <- df %>%
  group_by(payCardID, date) %>%
  summarise(n_trips = n(), .groups = "drop")

cat("  Distribusi trip per kartu per hari:\n")
tpd_table <- table(trips_per_day$n_trips)
for (i in seq_along(tpd_table)) {
  cat("    ", names(tpd_table)[i], "trip/hari:", tpd_table[i], "kartu-hari\n")
}

df <- df %>%
  left_join(trips_per_day, by = c("payCardID", "date")) %>%
  mutate(is_commuter = ifelse(n_trips == 2, 1L, 0L))
cat("  is_commuter -> ya:", sum(df$is_commuter == 1),
    "| tidak:", sum(df$is_commuter == 0), "\n")

# trip_num: urutan trip ke-berapa hari itu (untuk analisis)
df <- df %>%
  group_by(payCardID, date) %>%
  mutate(trip_num = rank(tapIn_hour, ties.method = "first")) %>%
  ungroup()

# Usia penumpang (tahun 2023, untuk referensi)
df$age <- 2023 - df$payCardBirthDate

# ============================================================
# STEP 6: Save data bersih (semua kolom berguna)
# ============================================================
cat("\n--- Step 6: Save data bersih ---\n")

if (!dir.exists("data_preparation/csv_outputs")) {
  dir.create("data_preparation/csv_outputs", recursive = TRUE)
}

data_clean <- df %>%
  select(
    transID, payCardID, payCardSex, age,
    corridorID, corridorName,
    tapInStopsName, tapInStopsLat, tapInStopsLon,
    tapOutStopsName, tapOutStopsLat, tapOutStopsLon,
    date, day_of_week,
    tapIn_hour, tapOut_hour, duration_minutes,
    is_weekend, is_commuter, n_trips, trip_num
  )

write_csv(data_clean, "data_preparation/csv_outputs/data_clean.csv")
cat("  Saved: data_clean.csv (", nrow(data_clean), "x", ncol(data_clean), ")\n")

# ============================================================
# STEP 7: Z-score normalisasi + simpan input GMM
# ============================================================
cat("\n--- Step 7: Z-score normalisasi ---\n")

# Z-score hanya untuk fitur kontinu (3 fitur)
# is_weekend dan is_commuter tetap 0/1 (biner)

means <- c(
  tapIn_hour       = mean(df$tapIn_hour),
  tapOut_hour      = mean(df$tapOut_hour),
  duration_minutes = mean(df$duration_minutes)
)
sds <- c(
  tapIn_hour       = sd(df$tapIn_hour),
  tapOut_hour      = sd(df$tapOut_hour),
  duration_minutes = sd(df$duration_minutes)
)

cat("  Mean tapIn_hour:", round(means["tapIn_hour"], 3), "\n")
cat("  Mean tapOut_hour:", round(means["tapOut_hour"], 3), "\n")
cat("  Mean duration:", round(means["duration_minutes"], 3), "menit\n")

gmm_input <- data.frame(
  tapIn_hour       = (df$tapIn_hour - means["tapIn_hour"]) / sds["tapIn_hour"],
  tapOut_hour      = (df$tapOut_hour - means["tapOut_hour"]) / sds["tapOut_hour"],
  duration_minutes = (df$duration_minutes - means["duration_minutes"]) / sds["duration_minutes"],
  is_weekend       = df$is_weekend,
  is_commuter      = df$is_commuter
)

write_csv(gmm_input, "tj180_final.csv")
cat("  Saved: tj180_final.csv (", nrow(gmm_input), "x", ncol(gmm_input), ")\n")

# Simpan parameter scaling
saveRDS(
  list(means = means, sds = sds),
  "data_preparation/artifacts/scaling_params.rds"
)

# ============================================================
# SUMMARY
# ============================================================
cat("\n")
cat(strrep("=", 60), "\n")
cat("PIPELINE SELESAI\n")
cat(strrep("-", 60), "\n")
cat("  Raw        :", nrow(raw), "baris\n")
cat("  Bersih     :", nrow(data_clean), "baris\n")
cat("  Retensi    :", round(nrow(data_clean) / nrow(raw) * 100, 1), "%\n")
cat("  Fitur GMM  : tapIn_hour(Z), tapOut_hour(Z), duration_minutes(Z)\n")
cat("               is_weekend(0/1), is_commuter(0/1)\n")
cat(strrep("=", 60), "\n\n")

# Simpan metadata
meta <- paste0(
  "=== PIPELINE METADATA (REVISI) ===\n",
  "Version     : 4.0 (REVISED)\n",
  "Input       : tj180.csv\n",
  "Records Raw : ", nrow(raw), "\n",
  "Records Final: ", nrow(data_clean), "\n",
  "Retention   : ", round(nrow(data_clean) / nrow(raw) * 100, 1), "%\n\n",
  "Steps:\n",
  "  1. Parse datetime\n",
  "  2. Drop trip tidak lengkap (tap-out kosong)\n",
  "  3. Hitung durasi, filter 0-180 menit\n",
  "  4. Filter jam operasional 05-22\n",
  "  5. Feature engineering (is_weekend, is_commuter)\n",
  "  6. Save data bersih\n",
  "  7. Z-score normalisasi (kontinu), simpan input GMM\n\n",
  "GMM Features (5):\n",
  "  tapIn_hour (Z), tapOut_hour (Z), duration_minutes (Z)\n",
  "  is_weekend (0/1), is_commuter (0/1)\n\n",
  "Created: ", as.character(Sys.time()), "\n",
  "R Version: ", paste0(R.version$major, ".", R.version$minor), "\n"
)
writeLines(meta, "data_preparation/artifacts/pipeline_metadata.txt")
