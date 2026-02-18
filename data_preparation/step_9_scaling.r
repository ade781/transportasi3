# ===================================================================
# STEP 9: FEATURE SCALING (MIN-MAX NORMALIZATION)
# ===================================================================
# Deskripsi:
#   - Normalisasi semua fitur numerik ke skala [0, 1]
#   - Metode: Min-Max Scaling → (x - min) / (max - min)
#   - Seluruh 12 kolom di-scale (bukan hanya kontinu)
#
# Kenapa perlu:
#   - GMM menggunakan covariance matrix; fitur dengan rentang besar
#     (mis. payAmount ribuan) akan mendominasi fitur skala kecil (0-1)
#   - Tanpa scaling → cluster bias ke fitur dengan nilai besar
#   - Min-Max dipilih karena semua fitur bounded dan tidak ada asumsi distribusi
#
# Input:  tj180_no_outlier.csv (dari Step 8)
# Output: tj180_scaled.csv (final - siap untuk modeling)
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 9: FEATURE SCALING (MIN-MAX NORMALIZATION)\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")

# =====================================================================
# LOAD DATA
# =====================================================================
input_file  <- "tj180_no_outlier.csv"
output_file <- "tj180_scaled.csv"

cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "| Columns:", ncol(data), "\n\n")

# =====================================================================
# DEFINISI KOLOM YANG AKAN DI-SCALE
# Scale semua kolom → pastikan semua fitur set kontribusinya seimbang
# =====================================================================
cols_to_scale <- c(
  # Route
  "corridorName_encoded",
  "tapInStopsName_encoded",
  "tapOutStopsName_encoded",
  
  # Payment
  "payCardBank_encoded",
  "payCardSex_encoded",
  "payAmount",
  
  # Temporal
  "hour_category_encoded",
  "weekday_encoded",
  
  # Journey
  "trip_duration_min"
)

# Pastikan semua kolom ada
missing_cols <- setdiff(cols_to_scale, names(data))
if (length(missing_cols) > 0) {
  stop("Kolom tidak ditemukan: ", paste(missing_cols, collapse = ", "))
}

# Pre-check: convert all columns to numeric (encoded columns may be character)
cat("=== PRE-CHECK: CONVERTING TO NUMERIC ===\n\n")
for (col in cols_to_scale) {
  if (!is.numeric(data[[col]])) {
    cat("  Converting", col, "to numeric...\n")
    data[[col]] <- as.numeric(data[[col]])
  }
}
cat("✓ All columns converted to numeric\n\n")

# Check for NA and handle
cat("=== PRE-CHECK: NA IN SCALING COLUMNS ===\n\n")
na_check <- sapply(cols_to_scale, function(col) sum(is.na(data[[col]])))
na_cols <- names(na_check[na_check > 0])

if (length(na_cols) > 0) {
  cat("Found NA in columns:\n")
  for (col in na_cols) {
    cat("  -", col, ":", na_check[[col]], "NA values\n")
  }
  cat("\nAction: Imputing with median\n\n")
  
  for (col in na_cols) {
    median_val <- median(data[[col]], na.rm = TRUE)
    data[[col]] <- ifelse(is.na(data[[col]]), median_val, data[[col]])
    cat("  ✓", col, "imputed with median:", round(median_val, 2), "\n")
  }
  cat("\n")
} else {
  cat("✓ No NA values found in scaling columns\n\n")
}

# =====================================================================
# MIN-MAX SCALING
# =====================================================================
cat("=== APPLYING MIN-MAX SCALING ===\n\n")

# Hitung min dan max untuk setiap kolom (simpan untuk artifacts di Step 10)
scaling_params <- tibble(
  Column  = cols_to_scale,
  Min_val = sapply(cols_to_scale, function(col) min(data[[col]], na.rm = TRUE)),
  Max_val = sapply(cols_to_scale, function(col) max(data[[col]], na.rm = TRUE))
) %>%
  mutate(Range = as.numeric(Max_val) - as.numeric(Min_val))

cat("Scaling parameters:\n")
print(scaling_params)
cat("\n")

# Apply scaling
data_scaled <- data
for (col in cols_to_scale) {
  min_val <- scaling_params$Min_val[scaling_params$Column == col]
  max_val <- scaling_params$Max_val[scaling_params$Column == col]
  range_val <- max_val - min_val
  
  if (range_val == 0) {
    # Konstan → semua jadi 0 (tidak ada variasi)
    data_scaled[[col]] <- 0
    cat("  ⚠ ", col, ": constant value, scaled to 0\n")
  } else {
    data_scaled[[col]] <- (data[[col]] - min_val) / range_val
    cat("  ✓ ", col, ": [", round(min_val, 3), ",", round(max_val, 3), "] → [0, 1]\n")
  }
}

cat("\n")

# =====================================================================
# VALIDATION: SEMUA NILAI HARUS [0, 1]
# =====================================================================
cat("=== VALIDATING SCALING RESULTS ===\n\n")

scale_check <- tibble(
  Column  = cols_to_scale,
  Min_after = sapply(cols_to_scale, function(col) round(min(data_scaled[[col]], na.rm = TRUE), 6)),
  Max_after = sapply(cols_to_scale, function(col) round(max(data_scaled[[col]], na.rm = TRUE), 6)),
  NA_count  = sapply(cols_to_scale, function(col) sum(is.na(data_scaled[[col]])))
)

print(scale_check)
cat("\n")

out_of_range <- scale_check %>% filter(Min_after < 0 | Max_after > 1)
if (nrow(out_of_range) > 0) {
  cat("⚠ WARNING: Ada nilai di luar [0,1]:\n")
  print(out_of_range)
} else {
  cat("✓ Semua nilai dalam rentang [0, 1]\n")
}

if (any(scale_check$NA_count > 0)) {
  stop("Scaling failed: ditemukan NA setelah scaling. Cek data input.")
}
cat("✓ Tidak ada NA setelah scaling\n\n")

# =====================================================================
# SAVE SCALING PARAMETERS (untuk Step 10 artifacts)
# =====================================================================
saveRDS(scaling_params, "data_preparation/artifacts/scaling_params.rds")
cat("✓ Scaling parameters saved to: data_preparation/artifacts/scaling_params.rds\n\n")

# =====================================================================
# SAVE OUTPUT
# =====================================================================
cat("Writing scaled data to:", output_file, "\n")
write_csv(data_scaled, output_file)

cat("✓ Step 9 complete!\n")
cat("  Records:", nrow(data_scaled), "\n")
cat("  Columns:", ncol(data_scaled), "\n")
cat("  Output file:", output_file, "\n\n")
cat("Output ready for STEP 10 (Save Artifacts) → MODELING\n")
