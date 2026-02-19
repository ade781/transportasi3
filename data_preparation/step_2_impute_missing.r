# ===================================================================
# STEP 2: IMPUTE MISSING VALUES (corridorName + corridorID)
# ===================================================================
# Deskripsi:
#   - Imputasi corridorName via mode per tapInStops
#   - Imputasi corridorID via mode per corridorName
#   - Kedua imputasi dalam satu step untuk efisiensi
#
# Metode : Mode-based lookup imputation
# Input  : tj180_step1.csv
# Output : tj180_step2.csv
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse = ""), "\n")
cat("STEP 2: IMPUTE MISSING VALUES\n")
cat(paste0(rep("=", 72), collapse = ""), "\n\n")

input_file <- "data_preparation/csv_outputs/step1.csv"
output_file <- "data_preparation/csv_outputs/step2.csv"

cat("Loading data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records loaded:", nrow(data), "\n\n")

# --- Helper ---
get_mode <- function(x) {
  x <- x[!is.na(x) & x != ""]
  if (length(x) == 0) {
    return(NA_character_)
  }
  names(sort(table(x), decreasing = TRUE))[1]
}

# =================================================================
# 2A: Impute corridorName via tapInStops
# =================================================================
miss_cn_before <- sum(is.na(data$corridorName) | data$corridorName == "")
cat("=== IMPUTE corridorName ===\n")
cat(
  "Missing before:", miss_cn_before,
  sprintf("(%.2f%%)\n", miss_cn_before / nrow(data) * 100)
)

cn_map <- data %>%
  group_by(tapInStops) %>%
  summarise(cn_mode = get_mode(corridorName), .groups = "drop")

data <- data %>%
  left_join(cn_map, by = "tapInStops") %>%
  mutate(corridorName = ifelse(is.na(corridorName) | corridorName == "",
    cn_mode, corridorName
  )) %>%
  select(-cn_mode)

miss_cn_after <- sum(is.na(data$corridorName) | data$corridorName == "")
cat(
  "Missing after :", miss_cn_after,
  sprintf("(%.2f%%)\n", miss_cn_after / nrow(data) * 100)
)
cat("Filled:", miss_cn_before - miss_cn_after, "\n\n")

# =================================================================
# 2B: Impute corridorID via corridorName
# =================================================================
miss_ci_before <- sum(is.na(data$corridorID) | data$corridorID == "")
cat("=== IMPUTE corridorID ===\n")
cat(
  "Missing before:", miss_ci_before,
  sprintf("(%.2f%%)\n", miss_ci_before / nrow(data) * 100)
)

ci_map <- data %>%
  filter(!is.na(corridorName) & corridorName != "") %>%
  group_by(corridorName) %>%
  summarise(ci_mode = get_mode(corridorID), .groups = "drop")

data <- data %>%
  left_join(ci_map, by = "corridorName") %>%
  mutate(corridorID = ifelse(is.na(corridorID) | corridorID == "",
    ci_mode, corridorID
  )) %>%
  select(-ci_mode)

miss_ci_after <- sum(is.na(data$corridorID) | data$corridorID == "")
cat(
  "Missing after :", miss_ci_after,
  sprintf("(%.2f%%)\n", miss_ci_after / nrow(data) * 100)
)
cat("Filled:", miss_ci_before - miss_ci_after, "\n\n")

# =================================================================
# SAVE
# =================================================================
write_csv(data, output_file)
cat("✓ Step 2 complete:", nrow(data), "records →", output_file, "\n")

cat("\n", paste0(rep("=", 72), collapse = ""), "\n")
cat("STEP 2 COMPLETED\n")
cat(paste0(rep("=", 72), collapse = ""), "\n")
