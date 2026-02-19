# ===================================================================
# STEP 5 — TRANSFORMASI WAKTU KE JAM DESIMAL
# ===================================================================
# Tujuan :
#   Mengonversi tapInTime_24h dan tapOutTime_24h menjadi jam desimal
#   (tapIn_hour, tapOut_hour), lalu memfilter data di luar jam
#   operasional TransJakarta (05:00–22:00).
#
# Alasan tidak menggunakan cyclic encoding (sin/cos):
#   TransJakarta beroperasi pada jendela waktu TERBATAS 05:00–22:00,
#   bukan sistem 24 jam siklikal. Discontinuity antara 22:00 dan
#   05:00 tidak relevan karena tidak ada layanan di luar rentang itu.
#   Representasi linier (jam desimal) lebih intuitif dan memadai
#   untuk model GMM pada konteks ini.
#
# Konversi:
#   08:30:00  →  8.50
#   17:45:00  → 17.75
#   Formula   :  jam + menit / 60
#
# Filter operasional:
#   5.0  ≤ tapIn_hour   ≤ 22.0
#   5.0  ≤ tapOut_hour  ≤ 22.0
#
# Input  : csv_outputs/step4.csv  (output Step 4)
# Output : csv_outputs/step5.csv
# ===================================================================

library(dplyr)
library(readr)
library(hms)

INPUT <- "data_preparation/csv_outputs/step4.csv"
OUTPUT <- "data_preparation/csv_outputs/step5.csv"

cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 5 — TRANSFORMASI WAKTU KE JAM DESIMAL\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")

data <- read_csv(INPUT, show_col_types = FALSE)
cat("Input :", nrow(data), "rows\n\n")

# ------------------------------------------------------------------
# Konversi ke jam desimal
# ------------------------------------------------------------------
# tapInTime_24h / tapOutTime_24h disimpan sebagai hms (seconds since midnight)
# Jam desimal = total_detik / 3600

data <- data %>%
    mutate(
        tapIn_hour  = as.numeric(tapInTime_24h) / 3600,
        tapOut_hour = as.numeric(tapOutTime_24h) / 3600
    )

cat("Distribusi tapIn_hour sebelum filter:\n")
cat(sprintf("  Min  : %.2f\n", min(data$tapIn_hour, na.rm = TRUE)))
cat(sprintf("  Max  : %.2f\n", max(data$tapIn_hour, na.rm = TRUE)))
cat(sprintf("  NA   : %d\n", sum(is.na(data$tapIn_hour))))
cat("Distribusi tapOut_hour sebelum filter:\n")
cat(sprintf("  Min  : %.2f\n", min(data$tapOut_hour, na.rm = TRUE)))
cat(sprintf("  Max  : %.2f\n", max(data$tapOut_hour, na.rm = TRUE)))
cat(sprintf("  NA   : %d\n\n", sum(is.na(data$tapOut_hour))))

# ------------------------------------------------------------------
# Filter jam operasional (05:00 – 22:00)
# ------------------------------------------------------------------
OP_START <- 5.0
OP_END <- 22.0

n_before <- nrow(data)
data_filtered <- data %>%
    filter(
        !is.na(tapIn_hour),  !is.na(tapOut_hour),
        tapIn_hour >= OP_START, tapIn_hour <= OP_END,
        tapOut_hour >= OP_START, tapOut_hour <= OP_END
    )
n_after <- nrow(data_filtered)

cat(sprintf("Filter operasional %02.0f:00 – %02.0f:00:\n", OP_START, OP_END))
cat(sprintf("  Sebelum : %d rows\n", n_before))
cat(sprintf("  Sesudah : %d rows\n", n_after))
cat(sprintf(
    "  Dropped : %d rows (%.2f%%)\n\n",
    n_before - n_after,
    (n_before - n_after) / n_before * 100
))

# ------------------------------------------------------------------
# Drop kolom hms asli (tidak dibutuhkan lagi)
# ------------------------------------------------------------------
result <- data_filtered %>%
    select(
        transID, payCardID, corridorID,
        tapInDate, tapOutDate,
        tapIn_hour, tapOut_hour
    )

cat("Output kolom:\n")
for (col in names(result)) {
    cat(sprintf("  %-20s [%s]\n", col, class(result[[col]])[1]))
}
cat("\nOutput:", nrow(result), "rows x", ncol(result), "cols\n")

write_csv(result, OUTPUT)
cat("Saved :", OUTPUT, "\n\n")
cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 5 COMPLETED\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")
