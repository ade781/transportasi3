# ===================================================================
# STEP 4 — FEATURE SELECTION
# ===================================================================
# Tujuan :
#   Memilih kolom minimum yang diperlukan untuk membentuk 3 fitur
#   inti GMM: tapIn_hour, tapOut_hour, duration_minutes.
#
# Alasan teknis:
#   GMM mengasumsikan fitur berdistribusi Gaussian dan bekerja pada
#   ruang fitur numerik kontinu. Identifier (transID, payCardID),
#   teks bebas (corridorName, tapInStopsName), dan kolom non-temporal
#   tidak relevan untuk segmentasi pola waktu perjalanan.
#
# Drop  : semua kecuali kolom waktu + referensi minimal
# Keep  : transID, payCardID, corridorID,
#          tapInDate, tapInTime_24h, tapOutDate, tapOutTime_24h
#
# Input  : csv_outputs/step3.csv   (output Step 3)
# Output : csv_outputs/step4.csv
# ===================================================================

library(dplyr)
library(readr)

INPUT <- "data_preparation/csv_outputs/step3.csv"
OUTPUT <- "data_preparation/csv_outputs/step4.csv"

cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 4 — FEATURE SELECTION\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")

data <- read_csv(INPUT, show_col_types = FALSE)
cat("Input :", nrow(data), "rows x", ncol(data), "cols\n")
cat("All columns:", paste(names(data), collapse = ", "), "\n\n")

keep_cols <- c(
    "transID",
    "payCardID",
    "corridorID",
    "tapInDate",
    "tapInTime_24h", # → tapIn_hour  (Step 5)
    "tapOutDate",
    "tapOutTime_24h" # → tapOut_hour (Step 5)
)

missing_cols <- setdiff(keep_cols, names(data))
if (length(missing_cols) > 0) {
    stop("Kolom tidak ditemukan: ", paste(missing_cols, collapse = ", "))
}

dropped <- setdiff(names(data), keep_cols)
cat("Dropped", length(dropped), "kolom:\n")
for (col in dropped) cat("  ✕", col, "\n")
cat("\n")

selected <- data %>% select(all_of(keep_cols))

cat("Retained", ncol(selected), "kolom:\n")
for (col in keep_cols) {
    cat(sprintf("  ✓ %-20s [%s]\n", col, class(selected[[col]])[1]))
}
cat("\nOutput:", nrow(selected), "rows x", ncol(selected), "cols\n")

write_csv(selected, OUTPUT)
cat("Saved :", OUTPUT, "\n\n")
cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 4 COMPLETED\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")
