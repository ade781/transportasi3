# ===================================================================
# STEP 2: IMPUTE CORRIDORNAME
# ===================================================================
# Deskripsi:
#   - Mengisi missing values pada kolom corridorName
#   - Metode: Lookup/Join-based Imputation
#   - Key: tapInStops
#   - Value: corridorName yang paling sering muncul (mode)
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 2: IMPUTE CORRIDORNAME\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")

# Input dan output files
input_file <- "tj180_step1.csv"
output_file <- "tj180_step2.csv"

# Load data from previous step
cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "\n\n")

# Function to get mode (most frequent non-empty value)
get_mode <- function(x) {
  x <- x[x != "" & !is.na(x)]  # Remove empty strings and NA
  if (length(x) == 0) return("")
  freq_table <- table(x)
  names(freq_table)[which.max(freq_table)]
}

# Check missing values before imputation
missing_before <- sum(is.na(data$corridorName) | data$corridorName == "")
pct_before <- (missing_before / nrow(data)) * 100

cat("BEFORE IMPUTATION:\n")
cat("Missing values in corridorName:", missing_before, 
    sprintf("(%.2f%%)", pct_before), "\n\n")

# Create mapping: tapInStops -> most frequent corridorName
cat("Creating mapping: tapInStops -> corridorName (mode)...\n")
corridorName_mapping <- data %>%
  group_by(tapInStops) %>%
  summarise(
    corridorName_mode = get_mode(corridorName),
    .groups = 'drop'
  )

cat("Mapping created for", nrow(corridorName_mapping), "unique tapInStops\n\n")

# Fill missing corridorName using the mapping
cat("Imputing missing values...\n")
data_imputed <- data %>%
  left_join(corridorName_mapping, by = "tapInStops") %>%
  mutate(
    corridorName = ifelse(
      is.na(corridorName) | corridorName == "",
      corridorName_mode,
      corridorName
    )
  ) %>%
  select(-corridorName_mode)  # Remove temporary column

# Check missing values after imputation
missing_after <- sum(is.na(data_imputed$corridorName) | data_imputed$corridorName == "")
pct_after <- (missing_after / nrow(data_imputed)) * 100
missing_filled <- missing_before - missing_after

cat("\nAFTER IMPUTATION:\n")
cat("Missing values in corridorName:", missing_after, 
    sprintf("(%.2f%%)", pct_after), "\n")
cat("Values filled:", missing_filled, 
    sprintf("(%.2f%% success rate)", (missing_filled/missing_before)*100), "\n\n")

# Display sample
cat("Sample of imputed data:\n")
print(head(data_imputed %>% select(tapInStops, corridorName), 10))
cat("\n")

# Save to CSV
cat("Saving imputed data to:", output_file, "\n")
readr::write_csv(data_imputed, output_file)
cat("File saved successfully!\n\n")

# Summary
cat("STEP 2 SUMMARY:\n")
cat("- Method: Mode-based imputation by tapInStops\n")
cat("- Missing before:", missing_before, "\n")
cat("- Missing after:", missing_after, "\n")
cat("- Missing filled:", missing_filled, "\n")
cat("- Success rate:", sprintf("%.2f%%", (missing_filled/missing_before)*100), "\n")

cat("\n", paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 2 COMPLETED\n")
cat(paste0(rep("=", 72), collapse=""), "\n")
