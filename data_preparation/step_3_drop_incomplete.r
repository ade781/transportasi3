# ===================================================================
# STEP 3: DROP INCOMPLETE TRANSACTIONS
# ===================================================================
# Deskripsi:
#   - Hapus baris yang tidak memiliki tap-out (tapOutStops = NA)
#   - Ini transaksi unfinis ished / batal — pattern bukan random
#   - Juga hapus baris yang tapOutTime_24h-nya NA
#
# Input  : tj180_step2.csv
# Output : tj180_cleaned.csv  (checkpoint — data bersih sebelum feature engineering)
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse = ""), "\n")
cat("STEP 3: DROP INCOMPLETE TRANSACTIONS\n")
cat(paste0(rep("=", 72), collapse = ""), "\n\n")

input_file <- "data_preparation/csv_outputs/step2.csv"
output_file <- "data_preparation/csv_outputs/step3.csv"

cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "\n\n")

# --- Identify incomplete ---
n_before <- nrow(data)
incomplete <- sum(is.na(data$tapOutStops) | data$tapOutStops == "")
cat(
  "Incomplete transactions (no tap-out):", incomplete,
  sprintf("(%.2f%%)\n", incomplete / n_before * 100)
)

# --- Drop ---
data_clean <- data %>%
  filter(!(is.na(tapOutStops) | tapOutStops == ""))

n_after <- nrow(data_clean)
cat("Records after drop:", format(n_after, big.mark = ","), "\n")
cat("Retention rate:", sprintf("%.2f%%", n_after / n_before * 100), "\n\n")

# --- Save ---
write_csv(data_clean, output_file)
cat("✓ Step 3 complete:", n_after, "records →", output_file, "\n")
# Juga tulis checkpoint ke root supaya manual-run mudah
readr::write_csv(data_clean, "tj180_cleaned.csv")
cat("  Checkpoint: tj180_cleaned.csv\n")

cat("\n", paste0(rep("=", 72), collapse = ""), "\n")
cat("STEP 3 COMPLETED\n")
cat(paste0(rep("=", 72), collapse = ""), "\n")
