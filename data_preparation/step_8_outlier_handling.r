# ===================================================================
# STEP 8: OUTLIER DETECTION & HANDLING
# ===================================================================
# Deskripsi:
#   - Deteksi dan tangani outlier pada fitur numerik kontinu
#   - Fokus pada: payAmount, trip_duration_min
#   - Metode: IQR-based capping (Winsorization)
#   - Catatan: fitur yang di-cap, bukan di-drop, agar data tidak berkurang
#
# Kenapa perlu:
#   - GMM sangat sensitif terhadap outlier ekstrem
#   - Outlier bisa "narik" centroid Gaussian dan membentuk cluster palsu
#   - trip_duration negatif = data corrupt, harus di-fix
#
# Input:  tj180_encoded.csv (dari Step 7)
# Output: tj180_no_outlier.csv
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 8: OUTLIER DETECTION & HANDLING\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")

# =====================================================================
# LOAD DATA
# =====================================================================
input_file  <- "tj180_encoded.csv"
output_file <- "tj180_no_outlier.csv"

cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "| Columns:", ncol(data), "\n\n")

# =====================================================================
# HELPER: IQR CAPPING (Winsorization)
# =====================================================================
iqr_cap <- function(x, lower_pct = 0.01, upper_pct = 0.99) {
  q_low  <- quantile(x, lower_pct, na.rm = TRUE)
  q_high <- quantile(x, upper_pct, na.rm = TRUE)
  list(
    x_capped  = pmin(pmax(x, q_low), q_high),
    q_low     = q_low,
    q_high    = q_high,
    n_capped_low  = sum(x < q_low,  na.rm = TRUE),
    n_capped_high = sum(x > q_high, na.rm = TRUE)
  )
}

# =====================================================================
# 0. PRE-HANDLING: NA IN ENCODED COLUMNS
# =====================================================================
cat("=== HANDLING NA IN ENCODED COLUMNS ===\n\n")

# Check for NA di semua encoded kolom
all_cols <- names(data)
na_cols_check <- sapply(all_cols, function(col) sum(is.na(data[[col]])))
na_cols_with_values <- na_cols_check[na_cols_check > 0]

if (length(na_cols_with_values) > 0) {
  cat("Found NA in columns:\n")
  for (col in names(na_cols_with_values)) {
    cat("  -", col, ":", na_cols_with_values[[col]], "NA values\n")
  }
  cat("\nAction: Imputing with mode (most frequent value)\n\n")
  
  # Impute NA dengan mode untuk tiap kolom
  for (col in names(na_cols_with_values)) {
    mode_val <- names(which.max(table(data[[col]], useNA = "no")))
    data[[col]] <- ifelse(is.na(data[[col]]), as.numeric(mode_val), data[[col]])
    cat("  ✓", col, "imputed with mode:", mode_val, "\n")
  }
  cat("\n")
} else {
  cat("✓ No NA values found in encoded columns\n\n")
}

# =====================================================================
# 1. QUALITY FIX: trip_duration_min
#    - Negatif = data corrupt → hapus row tersebut (structural error)
#    - Terlalu panjang (> 3 jam) = sangat mungkin anomali
# =====================================================================
cat("=== 1. trip_duration_min ===\n")
cat("Before fix:\n")
cat("  Min    :", min(data$trip_duration_min, na.rm = TRUE), "\n")
cat("  Max    :", max(data$trip_duration_min, na.rm = TRUE), "\n")
cat("  NA     :", sum(is.na(data$trip_duration_min)), "\n")
cat("  Negatif:", sum(data$trip_duration_min < 0, na.rm = TRUE), "\n\n")

# Drop row dengan durasi negatif (data corrupt)
n_negative <- sum(data$trip_duration_min < 0, na.rm = TRUE)
if (n_negative > 0) {
  data <- data %>% filter(is.na(trip_duration_min) | trip_duration_min >= 0)
  cat("  → Dropped", n_negative, "rows dengan durasi negatif\n")
}

# Impute NA trip_duration dengan median
n_na_dur <- sum(is.na(data$trip_duration_min))
if (n_na_dur > 0) {
  median_dur <- median(data$trip_duration_min, na.rm = TRUE)
  data <- data %>%
    mutate(trip_duration_min = if_else(is.na(trip_duration_min), median_dur, trip_duration_min))
  cat("  → Imputed", n_na_dur, "NA dengan median:", round(median_dur, 2), "\n")
}

# IQR cap trip_duration (1% - 99%)
dur_result <- iqr_cap(data$trip_duration_min, 0.01, 0.99)
data <- data %>% mutate(trip_duration_min = dur_result$x_capped)

cat("  → Capped at:", round(dur_result$q_low, 2), "(low) to", round(dur_result$q_high, 2), "(high)\n")
cat("  → Rows capped low :", dur_result$n_capped_low, "\n")
cat("  → Rows capped high:", dur_result$n_capped_high, "\n")
cat("After fix:\n")
cat("  Min:", min(data$trip_duration_min), "| Max:", max(data$trip_duration_min), "\n\n")

# =====================================================================
# 2. OUTLIER CAP: payAmount
# =====================================================================
cat("=== 2. payAmount ===\n")
cat("Before cap:\n")
cat("  Min   :", min(data$payAmount, na.rm = TRUE), "\n")
cat("  Max   :", max(data$payAmount, na.rm = TRUE), "\n")
cat("  Median:", median(data$payAmount, na.rm = TRUE), "\n")
cat("  Mean  :", round(mean(data$payAmount, na.rm = TRUE), 2), "\n\n")

pay_result <- iqr_cap(data$payAmount, 0.01, 0.99)
data <- data %>% mutate(payAmount = pay_result$x_capped)

cat("  → Capped at:", pay_result$q_low, "(low) to", pay_result$q_high, "(high)\n")
cat("  → Rows capped low :", pay_result$n_capped_low, "\n")
cat("  → Rows capped high:", pay_result$n_capped_high, "\n")
cat("After cap:\n")
cat("  Min:", min(data$payAmount), "| Max:", max(data$payAmount), "\n\n")

# =====================================================================
# 3. FINAL QUALITY CHECKS
# =====================================================================
cat("=== FINAL QUALITY CHECKS ===\n\n")

# Missing values check
na_counts <- colSums(is.na(data))
if (sum(na_counts) == 0) {
  cat("✓ Missing values: 0 (clean)\n")
} else {
  cat("⚠ Missing values found:\n")
  print(na_counts[na_counts > 0])
}

# Record count
cat("✓ Total records  :", nrow(data), "\n")
cat("✓ Total columns  :", ncol(data), "\n\n")

# Distribution summary untuk numeric kontinu
cat("Summary distribusi setelah outlier handling:\n")
print(data %>% select(payAmount, trip_duration_min) %>% summary())
cat("\n")

# =====================================================================
# SAVE OUTPUT
# =====================================================================
cat("Writing outlier-handled data to:", output_file, "\n")
write_csv(data, output_file)

cat("✓ Step 8 complete!\n")
cat("  Records:", nrow(data), "\n")
cat("  Columns:", ncol(data), "\n")
cat("  Output file:", output_file, "\n\n")
cat("Output ready for STEP 9 (Scaling)\n")
