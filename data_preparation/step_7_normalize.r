# ===================================================================
# STEP 7 — NORMALISASI (StandardScaler) + SIMPAN DATASET FINAL
# ===================================================================
# Tujuan :
#   Menormalisasi 3 fitur GMM menggunakan Z-score (mean=0, std=1)
#   dan menyimpan dataset final beserta parameter scaling.
#
# Mengapa normalisasi diperlukan:
#   GMM memestimasi covariance matrix setiap cluster. Jika skala
#   fitur berbeda (tapIn_hour: 5–22, duration_minutes: 1–180),
#   fitur berskala besar akan mendominasi covariance dan bias-kan
#   bentuk cluster. Z-score membuat semua fitur berkontribusi setara.
#
# Formula Z-score:
#   z = (x - mean) / sd
#
# Fitur yang dinormalisasi (3 fitur final GMM):
#   tapIn_hour       → jam masuk (desimal)
#   tapOut_hour      → jam keluar (desimal)
#   duration_minutes → durasi perjalanan (menit)
#
# Kolom referensi (transID, payCardID, corridorID) di-drop dari
# output final karena GMM hanya membutuhkan fitur numerik.
# Parameter scaling disimpan untuk inverse-transform bila dibutuhkan.
#
# Input  : csv_outputs/step6.csv   (output Step 6)
# Output : csv_outputs/step7.csv   (3 fitur ternormalisasi)
#          tj180_final.csv         (root-level input utama GMM)
#          artifacts/scaling_params.rds
#          artifacts/pipeline_metadata.txt
# ===================================================================

library(dplyr)
library(readr)

INPUT <- "data_preparation/csv_outputs/step6.csv"
OUTPUT <- "data_preparation/csv_outputs/step7.csv"
FINAL_OUT <- "tj180_final.csv" # root-level final output untuk GMM

cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 7 — NORMALISASI & SIMPAN DATASET FINAL\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")

data <- read_csv(INPUT, show_col_types = FALSE)
cat("Input :", nrow(data), "rows x", ncol(data), "cols\n\n")

# ------------------------------------------------------------------
# Kolom fitur GMM
# ------------------------------------------------------------------
FEATURE_COLS <- c("tapIn_hour", "tapOut_hour", "duration_minutes")

# ------------------------------------------------------------------
# Hitung parameter scaling (mean + sd per fitur)
# ------------------------------------------------------------------
scaling_params <- lapply(FEATURE_COLS, function(f) {
    list(
        mean = mean(data[[f]], na.rm = TRUE),
        sd   = sd(data[[f]], na.rm = TRUE)
    )
})
names(scaling_params) <- FEATURE_COLS

cat("Parameter Z-score:\n")
for (f in FEATURE_COLS) {
    cat(sprintf(
        "  %-22s  mean = %7.4f  sd = %7.4f\n",
        f, scaling_params[[f]]$mean, scaling_params[[f]]$sd
    ))
}
cat("\n")

# ------------------------------------------------------------------
# Terapkan Z-score
# ------------------------------------------------------------------
data_scaled <- data

for (f in FEATURE_COLS) {
    mu <- scaling_params[[f]]$mean
    sg <- scaling_params[[f]]$sd
    data_scaled[[paste0(f, "_z")]] <- (data[[f]] - mu) / sg
}

# Ambil hanya kolom ternormalisasi (nama baru: tanpa suffix _z
# supaya GMM bisa langsung pakai nama kolom asli)
final_cols <- paste0(FEATURE_COLS, "_z")
final_data <- data_scaled %>% select(all_of(final_cols))

# Rename: buang suffix _z
names(final_data) <- FEATURE_COLS

cat("Validasi hasil normalisasi:\n")
for (f in FEATURE_COLS) {
    cat(sprintf(
        "  %-22s  mean = %+.6f  sd = %.6f\n",
        f, mean(final_data[[f]]), sd(final_data[[f]])
    ))
}
cat("\n")

# ------------------------------------------------------------------
# Pastikan tidak ada NA
# ------------------------------------------------------------------
na_count <- sum(is.na(final_data))
if (na_count > 0) {
    warning("NA ditemukan setelah normalisasi: ", na_count)
} else {
    cat("✓ Tidak ada missing value\n\n")
}

# ------------------------------------------------------------------
# Simpan artifacts
# ------------------------------------------------------------------
if (!dir.exists("data_preparation/artifacts")) {
    dir.create("data_preparation/artifacts", recursive = TRUE)
}
saveRDS(scaling_params, "data_preparation/artifacts/scaling_params.rds")
cat("Saved: data_preparation/artifacts/scaling_params.rds\n")

# ------------------------------------------------------------------
# Simpan dataset final
# ------------------------------------------------------------------
write_csv(final_data, OUTPUT)
cat("Saved:", OUTPUT, "(", nrow(final_data), "rows x", ncol(final_data), "cols)\n")

# Root-level final output — input utama untuk GMM
write_csv(final_data, FINAL_OUT)
cat("Saved:", FINAL_OUT, "(root-level final output)\n\n")

# ------------------------------------------------------------------
# Pipeline metadata
# ------------------------------------------------------------------
meta_lines <- c(
    "=== PIPELINE METADATA ===",
    paste("Version     :", "3.0"),
    paste("Methodology :", "Simplified temporal feature pipeline"),
    paste("Target Model:", "Gaussian Mixture Model (GMM)"),
    "",
    paste("Input       :", "tj180.csv"),
    paste("Output      :", "tj180_final.csv"),
    paste("Records Raw :", "189500"),
    paste("Records Final:", nrow(final_data)),
    paste("Features    :", ncol(final_data)),
    "",
    "Features:",
    "  tapIn_hour        — jam masuk (desimal, Z-scored)",
    "  tapOut_hour       — jam keluar (desimal, Z-scored)",
    "  duration_minutes  — durasi perjalanan menit (Z-scored)",
    "",
    "Pipeline Steps:",
    "  Step 1 : Format datetime",
    "  Step 2 : Impute missing",
    "  Step 3 : Drop incomplete transactions",
    "  Step 4 : Feature selection (kolom waktu saja)",
    "  Step 5 : Decimal hour conversion + filter 05:00-22:00",
    "  Step 6 : Duration calculation & outlier removal",
    "  Step 7 : Z-score normalization + save",
    "",
    paste("Scaling     :", "Z-score (mean=0, sd=1)"),
    paste("Created     :", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
    paste("R Version   :", R.version$major, ".", R.version$minor, sep = "")
)

writeLines(meta_lines, "data_preparation/artifacts/pipeline_metadata.txt")
cat("Saved: data_preparation/artifacts/pipeline_metadata.txt\n\n")

# ------------------------------------------------------------------
# Summary
# ------------------------------------------------------------------
cat(paste0(rep("-", 68), collapse = ""), "\n")
cat("SUMMARY\n")
cat(paste0(rep("-", 68), collapse = ""), "\n")
cat(sprintf("  Total records  : %s\n", format(nrow(final_data), big.mark = ",")))
cat(sprintf("  Features       : %d\n", ncol(final_data)))
cat(sprintf(
    "  tapIn_hour     : %.2f – %.2f  (Z: %.3f – %.3f)\n",
    min(data$tapIn_hour), max(data$tapIn_hour),
    min(final_data$tapIn_hour), max(final_data$tapIn_hour)
))
cat(sprintf(
    "  tapOut_hour    : %.2f – %.2f  (Z: %.3f – %.3f)\n",
    min(data$tapOut_hour), max(data$tapOut_hour),
    min(final_data$tapOut_hour), max(final_data$tapOut_hour)
))
cat(sprintf(
    "  duration_min   : %.2f – %.2f  (Z: %.3f – %.3f)\n",
    min(data$duration_minutes), max(data$duration_minutes),
    min(final_data$duration_minutes), max(final_data$duration_minutes)
))
cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 7 COMPLETED\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")
