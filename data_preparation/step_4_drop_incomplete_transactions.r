# ===================================================================
# STEP 4: DROP INCOMPLETE TRANSACTIONS
# ===================================================================
# Deskripsi:
#   - Mengidentifikasi dan menghapus incomplete transactions
#   - Incomplete = missing tapOutStops (dan related tapOut columns)
#   - Ini adalah transactions yang tidak memiliki tap-out record
#
# Pattern:
#   Jika tapOutStops kosong → selalu ada tapOutStopsName, 
#   tapOutStopsLat, tapOutStopsLon, stopEndSeq, tapOutTime_24h kosong
#   (structural pattern, bukan random missing)
# ===================================================================

library(dplyr)
library(readr)

cat("\n")
cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 4: DROP INCOMPLETE TRANSACTIONS\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")

# Input dan output files
input_file <- "tj180_step3.csv"
output_file <- "tj180_cleaned.csv"

# Load data from previous step
cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "\n\n")

# =====================================================================
# IDENTIFY INCOMPLETE TRANSACTIONS
# =====================================================================
cat("Identifying incomplete transactions...\n")

# Count incomplete before
incomplete_rows <- data %>%
  filter(is.na(tapOutStops) | tapOutStops == "")

incomplete_before <- nrow(incomplete_rows)
pct_before <- (incomplete_before / nrow(data)) * 100

cat("Incomplete transactions found:", incomplete_before, 
    sprintf("(%.2f%%)", pct_before), "\n\n")

# Verify the pattern: tapOutStops missing correlates with other tapOut columns
cat("Verifying pattern of incomplete transactions:\n")
pattern_check <- incomplete_rows %>%
  summarise(
    tapOutStopsName_missing = sum(is.na(tapOutStopsName) | tapOutStopsName == ""),
    tapOutStopsLat_missing = sum(is.na(tapOutStopsLat)),
    tapOutStopsLon_missing = sum(is.na(tapOutStopsLon)),
    stopEndSeq_missing = sum(is.na(stopEndSeq)),
    tapOutTime_24h_missing = sum(is.na(tapOutTime_24h))
  )

cat("When tapOutStops is missing:\n")
for (col in names(pattern_check)) {
  val <- pattern_check[[col]][1]
  cat("  -", col, "missing in", val, "rows\n")
}
cat("\n")

# =====================================================================
# DROP INCOMPLETE TRANSACTIONS
# =====================================================================
cat("Dropping incomplete transactions...\n")
data_cleaned <- data %>%
  filter(!(is.na(tapOutStops) | tapOutStops == ""))

incomplete_after <- 0  # By definition, we removed all incomplete

cat("Incomplete transactions remaining:", incomplete_after, "\n")
cat("Transactions dropped:", incomplete_before, "\n\n")

# =====================================================================
# DATA QUALITY SUMMARY
# =====================================================================
cat("DATA QUALITY SUMMARY:\n")
cat("- Records before:", format(nrow(data), big.mark=","), "\n")
cat("- Records after: ", format(nrow(data_cleaned), big.mark=","), "\n")
cat("- Records dropped:", format(incomplete_before, big.mark=","), "\n")
cat("- Retention rate: ", sprintf("%.2f%%", (nrow(data_cleaned)/nrow(data))*100), "\n")
cat("- Columns:", ncol(data_cleaned), "\n\n")

# Display sample of remaining data
cat("Sample of complete transactions after dropping:\n")
print(head(data_cleaned %>% select(
  transID, corridorID, corridorName, 
  tapInStops, tapOutStops,
  tapInTime_24h, tapOutTime_24h
), 10))
cat("\n")

# =====================================================================
# SAVE CLEANED DATA
# =====================================================================
cat("Saving final cleaned data to:", output_file, "\n")
readr::write_csv(data_cleaned, output_file)
cat("File saved successfully!\n\n")

# =====================================================================
# STEP SUMMARY
# =====================================================================
cat("STEP 4 SUMMARY:\n")
cat("- Method: Drop rows with missing tapOutStops\n")
cat("- Rationale: Incomplete transactions (no tap-out record)\n")
cat("- Incomplete transactions identified:", incomplete_before, "\n")
cat("- Incomplete transactions dropped:", incomplete_before, "\n")
cat("- Final records:", nrow(data_cleaned), "\n")
cat("- Data retention:", sprintf("%.2f%%", (nrow(data_cleaned)/nrow(data))*100), "\n")

cat("\n")
cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 4 COMPLETED\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")
