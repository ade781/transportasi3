# ===================================================================
# STEP 6: FEATURE DROPPING (COLUMN SELECTION)
# ===================================================================
# Deskripsi:
#   - Identifikasi dan DROP kolom yang tidak perlu untuk modeling
#   - Keep hanya kolom relevan untuk GMM passenger segmentation
#   - Fokus: behavioral features (payment, temporal, route)
#
# Input:  tj180_cleaned.csv (dari Step 5)
# Output: tj180_dropped.csv (13 kolom pilihan)
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 6: FEATURE DROPPING (COLUMN SELECTION)\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")

# =====================================================================
# LOAD DATA
# =====================================================================
input_file <- "tj180_cleaned.csv"
output_file <- "tj180_dropped.csv"

cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "| Columns:", ncol(data), "\n\n")

# =====================================================================
# DROP UNNECESSARY COLUMNS
# =====================================================================
cat("=== DROPPING UNNECESSARY COLUMNS ===\n\n")

cat("Columns original:", ncol(data), "\n\n")

# Identifikasi kolom yang akan di-drop
drop_these_cols <- c(
  # Transaction identifiers (tracking only, no modeling value)
  "transID", "payCardID",
  
  # Personal info (PII atau sparse)
  "payCardName", "payCardBirthDate",
  
  # Stop codes (too granular, using names instead)
  "tapInStops", "tapOutStops",
  
  # Sequence numbers (not needed for segmentation)
  "stopStartSeq", "stopEndSeq",
  
  # Spatial coordinates (optional, can add later if needed)
  "tapInStopsLat", "tapInStopsLon", 
  "tapOutStopsLat", "tapOutStopsLon",
  
  # Raw datetime (already extracted into features)
  "tapInDate", "tapInTime_24h", "tapOutDate", "tapOutTime_24h",

  # Redundant / ambiguous features (dihapus untuk mengurangi noise pada GMM)
  "corridorID",   # redundan: sama info dengan corridorName
  "direction",    # ambigu: 0/1 tanpa referensi halte tetap per-koridor
  "day_type"      # redundan: fully derivable dari weekday (Senin-Jumat=Weekday, Sabtu-Minggu=Weekend)
)

# Find which columns exist in data
cols_to_drop <- drop_these_cols[drop_these_cols %in% names(data)]

cat("Columns to DROP (", length(cols_to_drop), "):\n")
for (col in cols_to_drop) {
  cat("  - ", col, "\n")
}
cat("\n")

# Drop columns
data_dropped <- data %>% select(-all_of(cols_to_drop))

cat("Columns after dropping:", ncol(data_dropped), "\n\n")

# =====================================================================
# PRE-CHECK: NA IN CATEGORICAL COLUMNS (akan di-encode nanti)
# =====================================================================
cat("=== PRE-CHECK: NA IN CATEGORICAL COLS (before encoding) ===\n\n")

categorical_cols <- c(
  "payCardSex", "hour_category", "weekday",
  "payCardBank", "corridorName",
  "tapInStopsName", "tapOutStopsName"
)

na_categorical <- sapply(categorical_cols, function(col) {
  if (col %in% names(data_dropped)) sum(is.na(data_dropped[[col]])) else 0
})

na_cat_check <- na_categorical[na_categorical > 0]
if (length(na_cat_check) > 0) {
  cat("⚠ Found NA in categorical columns:\n")
  for (col in names(na_cat_check)) {
    cat("  -", col, ":", na_cat_check[[col]], "NA (will be handled in Step 7)\n")
  }
  cat("\n")
} else {
  cat("✓ No NA in categorical columns\n\n")
}
cat("=== COLUMNS KEPT FOR MODELING ===\n\n")
cat("Total columns:", ncol(data_dropped), "\n\n")

col_info <- tibble(
  Column = names(data_dropped),
  `Data Type` = sapply(data_dropped, class),
  `Unique Values` = sapply(data_dropped, function(x) {
    n_distinct(x[!is.na(x)])
  })
) %>%
  mutate(
    Category = case_when(
      Column %in% c("corridorName", "tapInStopsName", "tapOutStopsName") ~ "Route",
      Column %in% c("payCardBank", "payCardSex", "payAmount") ~ "Payment",
      Column %in% c("hour_category", "weekday") ~ "Temporal",
      Column %in% c("trip_duration_min") ~ "Journey",
      TRUE ~ "Other"
    )
  )

print(col_info)
cat("\n")

# =====================================================================
# CATEGORY BREAKDOWN
# =====================================================================
cat("=== BREAKDOWN BY CATEGORY ===\n")
cat("Route features (3):\n")
cat("  - corridorName, tapInStopsName, tapOutStopsName\n\n")

cat("Payment features (3):\n")
cat("  - payCardBank, payCardSex, payAmount\n\n")

cat("Temporal features (2):\n")
cat("  - hour_category, weekday\n\n")

cat("Journey features (1):\n")
cat("  - trip_duration_min\n\n")

# =====================================================================
# SAVE OUTPUT
# =====================================================================
cat("Writing dropped data to:", output_file, "\n")
write_csv(data_dropped, output_file)

cat("✓ Step 6 complete!\n")
cat("  Records: ", nrow(data_dropped), "\n")
cat("  Columns: ", ncol(data_dropped), "\n")
cat("  Output file: ", output_file, "\n\n")

# =====================================================================
# SUMMARY
# =====================================================================
cat("=== STEP 6 SUMMARY ===\n")
cat("Original columns: ", ncol(data), "\n")
cat("Dropped columns: ", length(cols_to_drop), "\n")
cat("Remaining columns: ", ncol(data_dropped), "\n")
cat("\nOutput ready for STEP 7 (Feature Encoding)\n")
