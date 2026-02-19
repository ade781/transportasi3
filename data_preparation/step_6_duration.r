# ===================================================================
# STEP 6 — PEMBUATAN & VALIDASI DURASI PERJALANAN
# ===================================================================
# Tujuan :
#   Menghitung duration_minutes dari selisih tapOut_hour - tapIn_hour,
#   lalu membersihkan nilai yang tidak valid.
#
# Alasan pembersihan:
#   duration <= 0 : tap-out sebelum/sama dengan tap-in → error data.
#   duration > 180: perjalanan > 3 jam sangat tidak lazim di jaringan
#                   TransJakarta; kemungkinan besar karena lupa tap-out
#                   atau anomali sistem. Dibuang sebagai outlier.
#   NA            : baris tanpa waktu tap-out valid tidak bisa
#                   menghasilkan durasi — dibuang.
#
# Formula:
#   duration_minutes = (tapOut_hour - tapIn_hour) × 60
#
# Threshold:
#   0 < duration_minutes ≤ 180  (~ 0–3 jam)
#
# Input  : csv_outputs/step5.csv  (output Step 5)
# Output : csv_outputs/step6.csv
# ===================================================================

library(dplyr)
library(readr)

INPUT <- "data_preparation/csv_outputs/step5.csv"
OUTPUT <- "data_preparation/csv_outputs/step6.csv"

cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 6 — PEMBUATAN & VALIDASI DURASI\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")

data <- read_csv(INPUT, show_col_types = FALSE)
cat("Input :", nrow(data), "rows\n\n")

# ------------------------------------------------------------------
# Hitung duration_minutes
# ------------------------------------------------------------------
data <- data %>%
    mutate(
        duration_minutes = (tapOut_hour - tapIn_hour) * 60
    )

cat("Distribusi duration_minutes (raw):\n")
q <- quantile(data$duration_minutes,
    probs = c(0, .01, .05, .25, .5, .75, .95, .99, 1),
    na.rm = TRUE
)
for (p in names(q)) {
    cat(sprintf("  %-6s: %.2f menit\n", p, q[p]))
}
cat(sprintf("  NA    : %d\n\n", sum(is.na(data$duration_minutes))))

# ------------------------------------------------------------------
# Pembersihan
# ------------------------------------------------------------------
MAX_DURATION <- 180 # menit (3 jam)

n0 <- nrow(data)

# 1) Hapus NA
data_clean <- data %>% filter(!is.na(duration_minutes))
n_na <- n0 - nrow(data_clean)

# 2) Hapus duration <= 0
data_clean <- data_clean %>% filter(duration_minutes > 0)
n_non_pos <- n0 - n_na - nrow(data_clean)

# 3) Hapus duration > 180
data_clean <- data_clean %>% filter(duration_minutes <= MAX_DURATION)
n_outlier <- n0 - n_na - n_non_pos - nrow(data_clean)

cat("Pembersihan durasi:\n")
cat(sprintf("  Rows awal              : %d\n", n0))
cat(sprintf("  Hapus NA               : %d\n", n_na))
cat(sprintf("  Hapus dur ≤ 0          : %d\n", n_non_pos))
cat(sprintf("  Hapus dur > %d menit  : %d\n", MAX_DURATION, n_outlier))
cat(sprintf(
    "  Rows akhir             : %d  (%.2f%% retained)\n\n",
    nrow(data_clean),
    nrow(data_clean) / n0 * 100
))

cat("Distribusi duration_minutes (bersih):\n")
q2 <- quantile(data_clean$duration_minutes,
    probs = c(0, .25, .5, .75, .95, .99, 1)
)
for (p in names(q2)) {
    cat(sprintf("  %-6s: %.2f menit\n", p, q2[p]))
}
cat(sprintf("  Mean  : %.2f menit\n", mean(data_clean$duration_minutes)))
cat(sprintf("  SD    : %.2f menit\n\n", sd(data_clean$duration_minutes)))

# ------------------------------------------------------------------
# Output
# ------------------------------------------------------------------
result <- data_clean %>%
    select(
        transID, payCardID, corridorID,
        tapInDate, tapIn_hour, tapOut_hour, duration_minutes
    )

cat("Output:", nrow(result), "rows x", ncol(result), "cols\n")

write_csv(result, OUTPUT)
cat("Saved :", OUTPUT, "\n\n")
cat(paste0(rep("=", 68), collapse = ""), "\n")
cat("STEP 6 COMPLETED\n")
cat(paste0(rep("=", 68), collapse = ""), "\n\n")
