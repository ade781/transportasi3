library(readr)
library(dplyr)

data <- read_csv("tj180_cleaned.csv", show_col_types = FALSE)

cat("\n=== STEP 5 VERIFICATION ===\n\n")
cat("✓ Total records:", nrow(data), "\n")
cat("✓ Total kolom:", ncol(data), "\n\n")

cat("Sample data - NEW COLUMNS:\n")
print(head(data[c("tapInTime_24h", "tapOutTime_24h", "hour_category", "trip_duration_min")], 10))

cat("\n\nDistribusi hour_category:\n")
print(table(data$hour_category))

cat("\n\nTrip duration statistics (minutes):\n")
print(summary(data$trip_duration_min))
