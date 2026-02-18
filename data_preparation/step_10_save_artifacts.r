# ===================================================================
# STEP 10: SAVE PREPROCESSING ARTIFACTS
# ===================================================================
# Deskripsi:
#   - Simpan semua artifacts preprocessing untuk reproducibility
#   - Artifacts: encoding maps, scaling params, metadata pipeline
#   - Penting untuk: audit, debugging, deployment, reuse di model baru
#
# Kenapa perlu:
#   - Tanpa artifacts, run berikutnya bisa beda mapping → hasil beda
#   - Untuk prediksi data baru: harus pakai mapping/scaler YANG SAMA
#   - Memudahkan audit jika ada pertanyaan tentang proses
#
# Input:  tj180_scaled.csv (final)
# Output: artifacts/*.rds + pipeline_metadata.txt
#         tj180_final.csv (symlink nama final yang jelas)
# ===================================================================

library(dplyr)
library(readr)

cat(paste0(rep("=", 72), collapse=""), "\n")
cat("STEP 10: SAVE PREPROCESSING ARTIFACTS\n")
cat(paste0(rep("=", 72), collapse=""), "\n\n")

# =====================================================================
# SETUP ARTIFACTS DIRECTORY
# =====================================================================
artifacts_dir <- "data_preparation/artifacts"
if (!dir.exists(artifacts_dir)) {
  dir.create(artifacts_dir, recursive = TRUE)
  cat("✓ Created artifacts directory:", artifacts_dir, "\n")
} else {
  cat("✓ Artifacts directory exists:", artifacts_dir, "\n")
}

# =====================================================================
# LOAD FINAL DATA
# =====================================================================
input_file     <- "tj180_scaled.csv"
output_final   <- "tj180_final.csv"

cat("Loading final data from:", input_file, "\n")
data <- read_csv(input_file, show_col_types = FALSE)
cat("Records:", nrow(data), "| Columns:", ncol(data), "\n\n")

# =====================================================================
# REGENERATE & SAVE ENCODING MAPS
# Encode ulang dari tj180_dropped.csv untuk rebuild maps yang konsisten
# =====================================================================
cat("=== SAVING ENCODING MAPS ===\n\n")

# Rebuild encoding source
dropped_file <- "tj180_dropped.csv"
if (file.exists(dropped_file)) {
  data_raw <- read_csv(dropped_file, show_col_types = FALSE)
  
  create_label_map <- function(x) {
    unique_vals <- sort(unique(x[!is.na(x)]))
    setNames(seq_along(unique_vals), unique_vals)
  }
  
  # Encoding maps
  encoding_maps <- list(
    payCardSex     = c("M" = 0L, "F" = 1L),
    hour_category  = c("Pagi" = 1L, "Siang" = 2L, "Sore" = 3L, "Malam" = 4L),
    weekday        = c("Monday" = 1L, "Tuesday" = 2L, "Wednesday" = 3L,
                       "Thursday" = 4L, "Friday" = 5L, "Saturday" = 6L, "Sunday" = 7L),
    payCardBank    = create_label_map(data_raw$payCardBank),
    corridorName   = create_label_map(data_raw$corridorName),
    tapInStopsName = create_label_map(data_raw$tapInStopsName),
    tapOutStopsName= create_label_map(data_raw$tapOutStopsName)
  )
  
  saveRDS(encoding_maps, file.path(artifacts_dir, "encoding_maps.rds"))
  
  cat("  ✓ encoding_maps.rds saved\n")
  for (nm in names(encoding_maps)) {
    cat("    -", nm, ":", length(encoding_maps[[nm]]), "categories\n")
  }
  cat("\n")
} else {
  cat("  ⚠ tj180_dropped.csv tidak ditemukan - encoding maps di-skip\n\n")
}

# =====================================================================
# SAVE SCALING PARAMS (dari Step 9, pastikan tersedia)
# =====================================================================
cat("=== SAVING SCALING PARAMETERS ===\n\n")

scaling_file <- file.path(artifacts_dir, "scaling_params.rds")
if (file.exists(scaling_file)) {
  scaling_params <- readRDS(scaling_file)
  cat("  ✓ scaling_params.rds already saved\n")
  print(scaling_params)
  cat("\n")
} else {
  cat("  ⚠ scaling_params.rds belum ada - pastikan Step 9 sudah dijalankan\n\n")
}

# =====================================================================
# SAVE PIPELINE METADATA
# =====================================================================
cat("=== SAVING PIPELINE METADATA ===\n\n")

metadata <- list(
  pipeline_version  = "1.0",
  created_at        = format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
  input_raw         = "tj180.csv",
  output_final      = output_final,
  steps = c(
    "Step 1: Format Datetime",
    "Step 2: Impute corridorName",
    "Step 3: Impute corridorID",
    "Step 4: Drop Incomplete Transactions",
    "Step 5: Hour Categorization",
    "Step 6: Feature Dropping",
    "Step 7: Feature Encoding",
    "Step 8: Outlier Handling",
    "Step 9: Scaling (Min-Max)",
    "Step 10: Save Artifacts"
  ),
  final_shape = list(
    records = nrow(data),
    columns = ncol(data)
  ),
  column_names = names(data),
  dropped_columns = c(
    "transID", "payCardID", "payCardName", "payCardBirthDate",
    "tapInStops", "tapOutStops", "stopStartSeq", "stopEndSeq",
    "tapInStopsLat", "tapInStopsLon", "tapOutStopsLat", "tapOutStopsLon",
    "tapInDate", "tapInTime_24h", "tapOutDate", "tapOutTime_24h",
    "corridorID", "direction", "day_type"
  ),
  encoding_methods = list(
    Binary  = c("payCardSex"),
    Ordinal = c("hour_category", "weekday"),
    Label   = c("payCardBank", "corridorName",
                "tapInStopsName", "tapOutStopsName")
  ),
  scaling_method = "Min-Max [0, 1] applied to all columns",
  outlier_method = "IQR Capping (Winsorization) at 1%-99%"
)

saveRDS(metadata, file.path(artifacts_dir, "pipeline_metadata.rds"))
cat("  ✓ pipeline_metadata.rds saved\n\n")

# Simpan juga sebagai txt untuk mudah dibaca manusia
metadata_txt <- file.path(artifacts_dir, "pipeline_metadata.txt")
sink(metadata_txt)
cat("DATA PREPARATION PIPELINE METADATA\n")
cat(paste0(rep("=", 50), collapse = ""), "\n\n")
cat("Version    :", metadata$pipeline_version, "\n")
cat("Created at :", metadata$created_at, "\n")
cat("Input raw  :", metadata$input_raw, "\n")
cat("Output     :", metadata$output_final, "\n\n")
cat("PIPELINE STEPS:\n")
for (s in metadata$steps) cat(" -", s, "\n")
cat("\nFINAL SHAPE:\n")
cat("  Records:", metadata$final_shape$records, "\n")
cat("  Columns:", metadata$final_shape$columns, "\n\n")
cat("COLUMN NAMES:\n")
for (col in metadata$column_names) cat(" -", col, "\n")
cat("\nENCODING METHODS:\n")
cat("  Binary : ", paste(metadata$encoding_methods$Binary, collapse = ", "), "\n")
cat("  Ordinal: ", paste(metadata$encoding_methods$Ordinal, collapse = ", "), "\n")
cat("  Label  : ", paste(metadata$encoding_methods$Label, collapse = ", "), "\n\n")
cat("SCALING:", metadata$scaling_method, "\n")
cat("OUTLIER:", metadata$outlier_method, "\n")
sink()
cat("  ✓ pipeline_metadata.txt saved\n\n")

# =====================================================================
# SAVE FINAL COPY (tj180_final.csv)
# =====================================================================
cat("=== SAVING FINAL DATASET ===\n\n")
# Write ke tmp file dulu (nama baru, tidak konflik dengan OneDrive lock)
tmp_file <- paste0(output_final, ".tmp")
write_csv(data, tmp_file)
# Copy dengan overwrite=TRUE (lebih reliabel dari rename di Windows/OneDrive)
file.copy(tmp_file, output_final, overwrite = TRUE)
file.remove(tmp_file)
cat("  ✓ Final dataset saved as:", output_final, "\n\n")

# =====================================================================
# ARTIFACTS SUMMARY
# =====================================================================
cat("=== ARTIFACTS SUMMARY ===\n\n")

artifact_files <- list.files(artifacts_dir, full.names = TRUE)
for (f in artifact_files) {
  size_kb <- round(file.info(f)$size / 1024, 1)
  cat("  ✓", basename(f), "(", size_kb, "KB )\n")
}

cat("\n")
cat("=== PIPELINE DATA PREPARATION SELESAI ===\n\n")
cat("File final untuk modeling: tj180_final.csv\n")
cat("Total records: ", nrow(data), "\n")
cat("Total features: ", ncol(data), "\n")
cat("Semua fitur numerik, scaled [0,1], siap untuk GMM!\n")
