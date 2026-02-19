# ===================================================================
# STEP 1: FORMAT DATETIME
# ===================================================================
# Deskripsi:
#   - Parse kolom tapInTime dan tapOutTime dari format string
#     (m/d/Y H:M) menjadi Date dan Time terpisah
#   - Konversi waktu ke format 24 jam
#   - Hapus kolom tapInTime dan tapOutTime original
# ===================================================================

library(dplyr)
library(lubridate)
library(readr)

cat(paste0(rep("=", 72), collapse = ""), "\n")
cat("STEP 1: FORMAT DATETIME\n")
cat(paste0(rep("=", 72), collapse = ""), "\n\n")

# Input dan output files
input_file <- "tj180.csv"
output_file <- "data_preparation/csv_outputs/step1.csv"

# Load data
cat("Loading raw data from:", input_file, "\n")
data <- read.csv(input_file, stringsAsFactors = FALSE)
cat("Records loaded:", nrow(data), "\n")
cat("Columns:", ncol(data), "\n\n")

# Display sample original data
cat("Sample original datetime format:\n")
print(head(data %>% select(tapInTime, tapOutTime), 5))
cat("\n")

# Parse datetime columns
cat("Parsing datetime columns...\n")
data_processed <- data %>%
  mutate(
    # Parse tapInTime - tanpa timezone conversion
    tapInDateTime = as.POSIXct(tapInTime, format = "%m/%d/%Y %H:%M", tz = "UTC"),
    tapInDate = as.Date(tapInDateTime, tz = "UTC"),
    tapInTime_24h = format(tapInDateTime, "%H:%M:%S", tz = "UTC"),

    # Parse tapOutTime - tanpa timezone conversion
    tapOutDateTime = as.POSIXct(tapOutTime, format = "%m/%d/%Y %H:%M", tz = "UTC"),
    tapOutDate = as.Date(tapOutDateTime, tz = "UTC"),
    tapOutTime_24h = format(tapOutDateTime, "%H:%M:%S", tz = "UTC")
  ) %>%
  select(-c(tapInDateTime, tapOutDateTime, tapInTime, tapOutTime)) # Remove temp & original columns

cat("Datetime parsing completed!\n\n")

# Display sample processed data
cat("Sample parsed datetime:\n")
print(head(data_processed %>% select(tapInDate, tapInTime_24h, tapOutDate, tapOutTime_24h), 5))
cat("\n")

# Save to CSV
cat("Saving processed data to:", output_file, "\n")
readr::write_csv(data_processed, output_file)
cat("File saved successfully!\n\n")

# Summary
cat("STEP 1 SUMMARY:\n")
cat("- Original columns:", ncol(data), "\n")
cat("- Processed columns:", ncol(data_processed), "\n")
cat("- New columns added: tapInDate, tapInTime_24h, tapOutDate, tapOutTime_24h\n")
cat("- Removed columns: tapInTime, tapOutTime\n")
cat("- Total records:", nrow(data_processed), "\n")
cat(
  "\nDate range: ",
  as.character(min(data_processed$tapInDate, na.rm = TRUE)), " to ",
  as.character(max(data_processed$tapInDate, na.rm = TRUE)), "\n"
)

cat("\n", paste0(rep("=", 72), collapse = ""), "\n")
cat("STEP 1 COMPLETED\n")
cat(paste0(rep("=", 72), collapse = ""), "\n")
