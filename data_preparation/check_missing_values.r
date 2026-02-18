# ===================================================================
# UTILITY: CHECK MISSING VALUES - ALL COLUMNS
# ===================================================================
# Deskripsi:
#   Analisis missing values disemua kolom (ringkas & cepat)
#   Output: summary dengan Kolom | Missing | % | Status
#
# Gunakan:
#   source("data_preparation/check_missing_values.r")
# ===================================================================

library(dplyr)
library(readr)

cat("\n== MISSING VALUES ANALYSIS ==\n\n")

# Input file
input_file <- "tj180_cleaned.csv"
data <- read_csv(input_file, show_col_types = FALSE)

cat("File:", input_file, "| Records:", nrow(data), "| Columns:", ncol(data), "\n\n")

# =====================================================================
# HELPER FUNCTION: DETECT ALL FORMS OF MISSING
# =====================================================================
is_missing <- function(x) {
    # TRUE NA / NULL
    is.na(x) |
    # Empty strings
    (is.character(x) & x == "") |
    # String patterns: "NA", "na", "N/A", "n/a", etc.
    (is.character(x) & grepl("^(NA|na|N/A|n/a)$", x, perl = TRUE))
}

# =====================================================================
# TABEL MISSING VALUES
# =====================================================================
missing_summary <- tibble(
    Kolom = names(data),
    Missing = sapply(data, function(x) sum(is_missing(x))),
    Percent_val = sapply(data, function(x) (sum(is_missing(x)) / nrow(data)) * 100)
) %>%
    mutate(
        Percent = sprintf("%.2f%%", Percent_val),
        Status = case_when(
            Percent_val == 0 ~ "✓ Perfect",
            Percent_val < 1 ~ "✓ Excellent",
            Percent_val < 5 ~ "~ Good",
            Percent_val < 10 ~ "⚠ Fair",
            TRUE ~ "✗ Poor"
        )
    ) %>%
    select(Kolom, Missing, Percent, Status) %>%
    arrange(desc(Missing))

print(missing_summary, n = Inf)

# =====================================================================
# SUMMARY
# =====================================================================
total_cells <- nrow(data) * ncol(data)
total_missing <- sum(missing_summary$Missing, na.rm = TRUE)
quality_pct <- ((total_cells - total_missing) / total_cells) * 100

cat("\n")
cat("Overall Quality:", sprintf("%.2f%%", quality_pct), "\n")
cat("Perfect Columns:", nrow(filter(missing_summary, Missing == 0)), "/", ncol(data), "\n")
cat("Problem Columns:", nrow(filter(missing_summary, Missing > 0)), "/", ncol(data), "\n\n")
