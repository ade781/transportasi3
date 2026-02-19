# ===================================================================
# RUN ALL — Master Orchestrator Pipeline Data Preparation
# ===================================================================
# Pipeline: 7 langkah (Steps 1–7)
# Target  : Gaussian Mixture Model (GMM) — 3 fitur temporal
#
# Data Flow:
#   tj180.csv (raw, 189.500 records, 22 kolom)
#     → [S1] csv_outputs/step1.csv  (datetime parsed)
#     → [S2] csv_outputs/step2.csv  (missing imputed)
#     → [S3] csv_outputs/step3.csv  (incomplete dropped)  ← juga tj180_cleaned.csv
#     → [S4] csv_outputs/step4.csv  (kolom waktu dipilih)
#     → [S5] csv_outputs/step5.csv  (jam desimal, filter 05-22)
#     → [S6] csv_outputs/step6.csv  (durasi dihitung & dibersihkan)
#     → [S7] csv_outputs/step7.csv + tj180_final.csv  (Z-score, 3 fitur)
#
# Fitur Final (3):
#   tapIn_hour       — jam masuk desimal (Z-scored)
#   tapOut_hour      — jam keluar desimal (Z-scored)
#   duration_minutes — durasi perjalanan menit (Z-scored)
#
# Usage:
#   Rscript data_preparation/run_all.r
# ===================================================================

cat("\n")
cat(paste0(rep("#", 72), collapse = ""), "\n")
cat("#  TRANSJAKARTA DATA PREPARATION PIPELINE v3.0\n")
cat("#  Target: GMM Trip Segmentation (3 temporal features)\n")
cat(paste0(rep("#", 72), collapse = ""), "\n\n")

start_time <- Sys.time()

# =================================================================
# Pipeline steps
# =================================================================
steps <- list(
  list(
    script = "data_preparation/step_1_format_datetime.r",
    name = "[S1] Format Datetime"
  ),
  list(
    script = "data_preparation/step_2_impute_missing.r",
    name = "[S2] Impute Missing Values"
  ),
  list(
    script = "data_preparation/step_3_drop_incomplete.r",
    name = "[S3] Drop Incomplete Transactions"
  ),
  list(
    script = "data_preparation/step_4_feature_selection.r",
    name = "[S4] Feature Selection (kolom waktu)"
  ),
  list(
    script = "data_preparation/step_5_time_transform.r",
    name = "[S5] Decimal Hour + Filter 05:00-22:00"
  ),
  list(
    script = "data_preparation/step_6_duration.r",
    name = "[S6] Duration Calculation & Cleaning"
  ),
  list(
    script = "data_preparation/step_7_normalize.r",
    name = "[S7] Z-Score Normalization + Save"
  )
)

# =================================================================
# Ensure artifacts directory exists
# =================================================================
if (!dir.exists("data_preparation/artifacts")) {
  dir.create("data_preparation/artifacts", recursive = TRUE)
}

# =================================================================
# Execute pipeline
# =================================================================
failed <- FALSE

for (i in seq_along(steps)) {
  step <- steps[[i]]
  cat("\n")
  cat(paste0(rep("~", 72), collapse = ""), "\n")
  cat(sprintf("  RUNNING STEP %d/%d: %s\n", i, length(steps), step$name))
  cat(paste0(rep("~", 72), collapse = ""), "\n\n")

  step_start <- Sys.time()

  result <- tryCatch(
    {
      source(step$script, local = FALSE, echo = FALSE)
      "SUCCESS"
    },
    error = function(e) {
      cat("\n❌ ERROR in Step", i, ":", e$message, "\n")
      return(paste("FAILED:", e$message))
    }
  )

  step_duration <- round(difftime(Sys.time(), step_start, units = "secs"), 1)

  if (startsWith(result, "FAILED")) {
    cat(sprintf("\n❌ Step %d FAILED after %.1f seconds\n", i, step_duration))
    cat("   Pipeline stopped. Fix the error and rerun.\n")
    failed <- TRUE
    break
  } else {
    cat(sprintf("\n  ⏱ Step %d completed in %.1f seconds\n", i, step_duration))
  }
}

# =================================================================
# Intermediate files sekarang ada di data_preparation/csv_outputs/
# Tidak perlu hapus manual — semua tertata rapi dalam satu folder.
# =================================================================

# =================================================================
# Final summary
# =================================================================
total_duration <- round(difftime(Sys.time(), start_time, units = "secs"), 1)

cat("\n")
cat(paste0(rep("#", 72), collapse = ""), "\n")
if (failed) {
  cat("#  PIPELINE FAILED\n")
} else {
  cat("#  PIPELINE COMPLETED SUCCESSFULLY\n")
  cat(sprintf("#  Total time: %.1f seconds\n", total_duration))

  if (file.exists("tj180_final.csv")) {
    final <- readr::read_csv("tj180_final.csv", show_col_types = FALSE)
    cat(sprintf(
      "#  Final dataset: %d records × %d features\n",
      nrow(final), ncol(final)
    ))
    cat("#  Features:", paste(names(final), collapse = ", "), "\n")
  }

  cat("#\n")
  cat("#  Files:\n")
  cat("#    data_preparation/csv_outputs/   — semua CSV intermediate (step1–step7)\n")
  cat("#    tj180_final.csv                 — GMM input (3 features, Z-scored)\n")
  cat("#    tj180_cleaned.csv               — Checkpoint Step 3\n")
  cat("#    artifacts/scaling_params.rds    — Z-score params\n")
  cat("#    artifacts/pipeline_metadata.txt\n")
}
cat(paste0(rep("#", 72), collapse = ""), "\n\n")
