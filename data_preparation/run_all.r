# ===================================================================
# DATA PREPARATION - MASTER SCRIPT
# ===================================================================
# Deskripsi:
#   Script ini menjalankan semua tahapan data preparation secara 
#   berurutan dari raw data hingga encoded data siap modeling
#
# Steps:
#   1. Format Datetime - Parse dan format tanggal/waktu
#   2. Impute corridorName - Isi missing values menggunakan tapInStops
#   3. Impute corridorID - Isi missing values menggunakan corridorName
#   4. Drop Incomplete - Hapus incomplete transactions (missing tapOut)
#   5. Hour Categorization - Buat feature: hour_category, weekday, day_type
#   6. Feature Dropping - Drop kolom tidak perlu untuk modeling
#   7. Feature Encoding - Encode categorical variables menjadi numeric
#   8. Outlier Handling - IQR capping pada fitur numerik kontinu
#   9. Scaling - Min-Max normalization [0,1] semua fitur
#   10. Save Artifacts - Simpan encoding maps, scaling params, metadata
#
# Output: tj180_final.csv (FINAL - ready for modeling)
# ===================================================================

library(dplyr)

# Set working directory to parent folder
setwd("c:\\Users\\ad\\OneDrive\\Dokumen\\ad\\COBA\\transportasi3")

# Display header
cat("\n")
cat("###################################################################\n")
cat("##                                                               ##\n")
cat("##          DATA PREPARATION - TRANSPORTASI PIPELINE            ##\n")
cat("##                                                               ##\n")
cat("###################################################################\n")
cat("\n")

start_time <- Sys.time()
cat("Pipeline started at:", format(start_time, "%Y-%m-%d %H:%M:%S"), "\n\n")

# =====================================================================
# STEP 1: Format Datetime
# =====================================================================
cat("Running STEP 1: Format Datetime...\n\n")
tryCatch({
  source("data_preparation/step_1_format_datetime.r")
  cat("\n✓ Step 1 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 1 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 1")
})

# =====================================================================
# STEP 2: Impute corridorName
# =====================================================================
cat("\nRunning STEP 2: Impute corridorName...\n\n")
tryCatch({
  source("data_preparation/step_2_impute_corridorname.r")
  cat("\n✓ Step 2 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 2 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 2")
})

# =====================================================================
# STEP 3: Impute corridorID
# =====================================================================
cat("\nRunning STEP 3: Impute corridorID...\n\n")
tryCatch({
  source("data_preparation/step_3_impute_corridorid.r")
  cat("\n✓ Step 3 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 3 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 3")
})

# =====================================================================
# STEP 4: Drop Incomplete Transactions
# =====================================================================
cat("\nRunning STEP 4: Drop Incomplete Transactions...\n\n")
tryCatch({
  source("data_preparation/step_4_drop_incomplete_transactions.r")
  cat("\n✓ Step 4 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 4 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 4")
})

# =====================================================================
# STEP 5: Hour Categorization & Trip Duration
# =====================================================================
cat("\nRunning STEP 5: Hour Categorization & Trip Duration...\n\n")
tryCatch({
  source("data_preparation/step_5_hour_categorization.r")
  cat("\n✓ Step 5 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 5 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 5")
})

# =====================================================================
# STEP 6: Feature Dropping
# =====================================================================
cat("\nRunning STEP 6: Feature Dropping...\n\n")
tryCatch({
  source("data_preparation/step_6_feature_dropping.r")
  cat("\n✓ Step 6 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 6 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 6")
})

# =====================================================================
# STEP 7: Feature Encoding
# =====================================================================
cat("\nRunning STEP 7: Feature Encoding...\n\n")
tryCatch({
  source("data_preparation/step_7_feature_encoding.r")
  cat("\n✓ Step 7 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 7 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 7")
})

# =====================================================================
# STEP 8: Outlier Handling
# =====================================================================
cat("\nRunning STEP 8: Outlier Handling...\n\n")
tryCatch({
  source("data_preparation/step_8_outlier_handling.r")
  cat("\n✓ Step 8 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 8 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 8")
})

# =====================================================================
# STEP 9: Scaling
# =====================================================================
cat("\nRunning STEP 9: Feature Scaling...\n\n")
tryCatch({
  source("data_preparation/step_9_scaling.r")
  cat("\n✓ Step 9 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 9 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 9")
})

# =====================================================================
# STEP 10: Save Artifacts
# =====================================================================
cat("\nRunning STEP 10: Save Artifacts...\n\n")
tryCatch({
  source("data_preparation/step_10_save_artifacts.r")
  cat("\n✓ Step 10 completed successfully\n\n")
}, error = function(e) {
  cat("\n✗ Step 10 failed:", conditionMessage(e), "\n")
  stop("Pipeline stopped due to error in Step 10")
})

# =====================================================================
# Pipeline Summary
# =====================================================================
end_time <- Sys.time()
duration <- as.numeric(difftime(end_time, start_time, units = "secs"))

cat("\n")
cat("###################################################################\n")
cat("##                    PIPELINE COMPLETED                         ##\n")
cat("###################################################################\n")
cat("\n")
cat("Summary:\n")
cat("- All 10 steps completed successfully\n")
cat("- Output file: tj180_final.csv (ready for modeling)\n")
cat("- Started at:", format(start_time, "%Y-%m-%d %H:%M:%S"), "\n")
cat("- Finished at:", format(end_time, "%Y-%m-%d %H:%M:%S"), "\n")
cat("- Duration:", sprintf("%.2f seconds", duration), "\n")
cat("\n")

# Verify final output
if (file.exists("tj180_final.csv")) {
  final_data <- read.csv("tj180_final.csv")
  cat("Final data verification:\n")
  cat("- Total records:", nrow(final_data), "\n")
  cat("- Total columns:", ncol(final_data), "\n")
  cat("\n✓ Data preparation pipeline completed successfully!\n")
  cat("✓ Data ready for modeling (GMM clustering, etc.)\n\n")
} else {
  cat("\n✗ Warning: Output file tj180_final.csv not found!\n\n")
}

# Clean up intermediate files
cat("Cleaning up intermediate files...\n")
if (file.exists("tj180_step1.csv"))     file.remove("tj180_step1.csv")
if (file.exists("tj180_step2.csv"))     file.remove("tj180_step2.csv")
if (file.exists("tj180_step3.csv"))     file.remove("tj180_step3.csv")
if (file.exists("tj180_dropped.csv"))   file.remove("tj180_dropped.csv")
if (file.exists("tj180_encoded.csv"))   file.remove("tj180_encoded.csv")
if (file.exists("tj180_no_outlier.csv")) file.remove("tj180_no_outlier.csv")
if (file.exists("tj180_scaled.csv"))    file.remove("tj180_scaled.csv")
cat("✓ Intermediate files removed\n\n")
