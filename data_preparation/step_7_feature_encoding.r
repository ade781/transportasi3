# ===================================================================
# STEP 7: FEATURE ENCODING (CATEGORICAL TO NUMERIC)
# ===================================================================
# Deskripsi:
#   - Encode semua kolom categorical menjadi numeric
#   - Siap untuk algorithms yang butuh numeric input (GMM, clustering)
#   - Metode: Binary, Ordinal, Label Encoding
#
# Input:  tj180_dropped.csv (dari Step 6 - sudah filtered)
# Output: tj180_encoded.csv (final ready for modeling)
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 7: FEATURE ENCODING (CATEGORICAL TO NUMERIC)\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")

# =====================================================================
# LOAD DATA
# =====================================================================
input_file <- "tj180_dropped.csv"
output_file <- "tj180_encoded.csv"

cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "| Columns:", ncol(data), "\n\n")

# =====================================================================
# ENCODING FUNCTIONS
# =====================================================================

# Create label encoding map (kategori -> numeric)
create_label_map <- function(x) {
  unique_vals <- sort(unique(x[!is.na(x)]))
  setNames(seq_along(unique_vals), unique_vals)
}

# Apply encoding menggunakan map (handle NA gracefully)
apply_encoding <- function(x, encoding_map) {
  # Preserve NA values
  result <- as.integer(encoding_map[as.character(x)])
  result
}

# =====================================================================
# DISPLAY COLUMNS BEFORE ENCODING
# =====================================================================
cat("=== COLUMNS BEFORE ENCODING ===\n")
cat("Total columns: ", ncol(data), "\n\n")

print(tibble(
  Column = names(data),
  Type = sapply(data, class),
  Unique = sapply(data, function(x) n_distinct(x[!is.na(x)]))
))

cat("\n")

# =====================================================================
# PRE-CHECK: DETECT UNMAPPED VALUES (akan di-handle di validation)
# =====================================================================
cat("=== PRE-CHECK: UNMAPPED VALUES ===\n\n")

unmapped_summary <- tibble(
  Column = c(
    "payCardSex", "hour_category", "weekday",
    "payCardBank", "corridorName",
    "tapInStopsName", "tapOutStopsName"
  ),
  Unique_values = sapply(c(
    "payCardSex", "hour_category", "weekday",
    "payCardBank", "corridorName",
    "tapInStopsName", "tapOutStopsName"
  ), function(col) n_distinct(data[[col]][!is.na(data[[col]])]))
)

print(unmapped_summary)
cat("\n")

# =====================================================================
# 1. BINARY ENCODING: payCardSex (M/F -> 0/1)
# =====================================================================
cat("1. Encoding payCardSex (M/F -> 0/1)...\n")
sex_map <- c("M" = 0, "F" = 1)
data <- data %>%
  mutate(payCardSex_encoded = as.integer(sex_map[payCardSex]))
cat("   ✓ M=0, F=1\n\n")

# =====================================================================
# 2. ORDINAL ENCODING: hour_category (Pagi/Siang/Sore/Malam -> 1/2/3/4)
# =====================================================================
cat("3. Encoding hour_category (Pagi/Siang/Sore/Malam -> 1/2/3/4)...\n")
hour_map <- c("Pagi" = 1, "Siang" = 2, "Sore" = 3, "Malam" = 4)
data <- data %>%
  mutate(hour_category_encoded = as.integer(hour_map[hour_category]))
cat("   ✓ Pagi=1, Siang=2, Sore=3, Malam=4 (Ordinal)\n\n")

# =====================================================================
# 4. ORDINAL ENCODING: weekday (Monday-Sunday -> 1-7)
# =====================================================================
cat("4. Encoding weekday (Monday-Sunday -> 1-7)...\n")
weekday_map <- c("Monday" = 1, "Tuesday" = 2, "Wednesday" = 3, "Thursday" = 4,
                 "Friday" = 5, "Saturday" = 6, "Sunday" = 7)
data <- data %>%
  mutate(weekday_encoded = as.integer(weekday_map[weekday]))
cat("   ✓ Monday=1, Tuesday=2, ..., Sunday=7 (Ordinal)\n\n")

# =====================================================================
# 5. LABEL ENCODING: payCardBank
# =====================================================================
cat("5. Encoding payCardBank...\n")
bank_unique <- data %>% summarise(n = n_distinct(payCardBank)) %>% pull(n)
cat("   Unique banks:", bank_unique, "\n")

bank_map <- create_label_map(data$payCardBank)
data <- data %>%
  mutate(payCardBank_encoded = apply_encoding(payCardBank, bank_map))
cat("   ✓ Label encoded (alphabetical order)\n\n")

# =====================================================================
# 6. LABEL ENCODING: corridorName
# =====================================================================
cat("6. Encoding corridorName...\n")
corridor_unique <- data %>% summarise(n = n_distinct(corridorName)) %>% pull(n)
cat("   Unique corridors:", corridor_unique, "\n")

corridor_map <- create_label_map(data$corridorName)
data <- data %>%
  mutate(corridorName_encoded = apply_encoding(corridorName, corridor_map))
cat("   ✓ Label encoded\n\n")

# =====================================================================
# 6. LABEL ENCODING: tapInStopsName
# =====================================================================
cat("6. Encoding tapInStopsName...\n")
tapin_unique <- data %>% summarise(n = n_distinct(tapInStopsName)) %>% pull(n)
cat("   Unique tap-in stops:", tapin_unique, "\n")

tapinstops_map <- create_label_map(data$tapInStopsName)
data <- data %>%
  mutate(tapInStopsName_encoded = apply_encoding(tapInStopsName, tapinstops_map))
cat("   ✓ Label encoded\n\n")

# =====================================================================
# 9. LABEL ENCODING: tapOutStopsName
# =====================================================================
cat("7. Encoding tapOutStopsName...\n")
tapout_unique <- data %>% summarise(n = n_distinct(tapOutStopsName)) %>% pull(n)
cat("   Unique tap-out stops:", tapout_unique, "\n")

tapoutstops_map <- create_label_map(data$tapOutStopsName)
data <- data %>%
  mutate(tapOutStopsName_encoded = apply_encoding(tapOutStopsName, tapoutstops_map))
cat("   ✓ Label encoded\n\n")

# =====================================================================
# VALIDATION: CHECK ENCODING RESULTS
# =====================================================================
cat("=== VALIDATING ENCODED COLUMNS ===\n")
encoded_cols <- c(
  "payCardSex_encoded", "hour_category_encoded", "weekday_encoded",
  "payCardBank_encoded", "corridorName_encoded",
  "tapInStopsName_encoded", "tapOutStopsName_encoded"
)

na_summary <- sapply(encoded_cols, function(col_name) {
  sum(is.na(data[[col_name]]))
})

validation_result <- tibble(
  Encoded_Column = names(na_summary),
  NA_Count = as.integer(na_summary),
  Pct_NA = round(as.numeric(na_summary) / nrow(data) * 100, 2)
)

print(validation_result)
cat("\n")

# Warning jika ada NA, tapi jangan fail (bisa dari unmapped value atau NA di source)
total_na <- sum(na_summary)
na_pct <- total_na / (nrow(data) * length(encoded_cols)) * 100

if (total_na > 0) {
  cat("⚠ WARNING: Ada total", total_na, "NA di encoded columns (", 
      round(na_pct, 3), "% dari total data)\n")
  cat("  Kemungkinan: unmapped values atau NA di source data\n")
  cat("  Action: NA akan di-handle di Step 8 (outlier handling)\n\n")
} else {
  cat("✓ Validation passed: tidak ada NA pada semua encoded columns\n\n")
}

# =====================================================================
# SELECT & REORDER FINAL COLUMNS
# =====================================================================
cat("=== CREATING FINAL ENCODED DATASET ===\n\n")

data_encoded <- data %>%
  select(
    # Route (encoded)
    corridorName_encoded,
    tapInStopsName_encoded,
    tapOutStopsName_encoded,
    
    # Payment (mixed)
    payCardBank_encoded,
    payCardSex_encoded,
    payAmount,
    
    # Temporal (encoded)
    hour_category_encoded,
    weekday_encoded,
    
    # Journey (original numeric)
    trip_duration_min
  )

cat("Final output columns:", ncol(data_encoded), "\n")
cat("Output column names:\n")
for (i in seq_along(names(data_encoded))) {
  cat("  ", i, ". ", names(data_encoded)[i], "\n", sep="")
}
cat("\n")

# =====================================================================
# SAVE OUTPUT
# =====================================================================
cat("Writing encoded data to:", output_file, "\n")
write_csv(data_encoded, output_file)

cat("✓ Step 7 complete!\n")
cat("  Records: ", nrow(data_encoded), "\n")
cat("  Columns: ", ncol(data_encoded), "\n")
cat("  Output file: ", output_file, "\n\n")

# =====================================================================
# ENCODING SUMMARY TABLE
# =====================================================================
cat("=== ENCODING SUMMARY ===\n\n")

summary_table <- tibble(
  `Original Column` = c("payCardSex", "hour_category", "weekday",
                        "payCardBank", "corridorName",
                        "tapInStopsName", "tapOutStopsName"),
  `Encoding Type` = c("Binary", "Ordinal", "Ordinal",
                      "Label", "Label", "Label", "Label"),
  `Encoded Column` = c("payCardSex_encoded",
                       "hour_category_encoded", "weekday_encoded",
                       "payCardBank_encoded", "corridorName_encoded",
                       "tapInStopsName_encoded", "tapOutStopsName_encoded"),
  `Values` = c("0/1", "1-4", "1-7", 
               sprintf("%d", bank_unique), sprintf("%d", corridor_unique),
               sprintf("%d", tapin_unique), sprintf("%d", tapout_unique))
)

print(summary_table)

cat("\n")
cat("=== STEP 7 COMPLETE ===\n")
cat("All categorical variables encoded and ready for modeling!\n")
