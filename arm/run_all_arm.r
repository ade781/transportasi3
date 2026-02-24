# ===================================================================
# RUN ALL — ARM PIPELINE (per cluster)
# ===================================================================
# Menjalankan seluruh tahapan ARM secara berurutan.
#
# PRASYARAT: GMM pipeline sudah selesai dijalankan terlebih dahulu.
#   Jalankan gmm/run_all_gmm.r sebelum skrip ini.
#   File yang dibutuhkan:
#     - gmm/hasil/cluster_labeled.csv
#     - gmm/hasil/optimal_k.txt
#
# Jalankan dari root direktori proyek:
#   Rscript arm/run_all_arm.r
# ===================================================================

root <- tryCatch(
    { dirname(rstudioapi::getActiveDocumentContext()$path); ".." },
    error = function(e) "."
)
if (file.exists("tj180_final.csv")) root <- "."
setwd(root)

# --- Cek prasyarat GMM ---
if (!file.exists("gmm/hasil/cluster_labeled.csv")) {
    stop(paste0(
        "File gmm/hasil/cluster_labeled.csv tidak ditemukan.\n",
        "Jalankan GMM pipeline terlebih dahulu: Rscript gmm/run_all_gmm.r"
    ))
}
if (!file.exists("gmm/hasil/optimal_k.txt")) {
    stop(paste0(
        "File gmm/hasil/optimal_k.txt tidak ditemukan.\n",
        "Jalankan GMM pipeline terlebih dahulu: Rscript gmm/run_all_gmm.r"
    ))
}

K_opt <- as.integer(trimws(readLines("gmm/hasil/optimal_k.txt", warn = FALSE)[1]))
cat(strrep("=", 60), "\n")
cat(sprintf(" ARM PIPELINE — START  (K=%d cluster dari GMM)\n", K_opt))
cat(strrep("=", 60), "\n\n")

steps <- list(
    list(file = "arm/01_arm_dataset.r",   label = "01_arm_dataset.r   (buat transaksi per cluster)"),
    list(file = "arm/02_arm_fpgrowth.r",  label = "02_arm_fpgrowth.r  (FP-Growth per cluster)    "),
    list(file = "arm/03_arm_analysis.r",  label = "03_arm_analysis.r  (analisis & ringkasan)      ")
)

total_start <- proc.time()

for (s in steps) {
    t0 <- proc.time()
    source(s$file, echo = FALSE)
    elapsed <- round((proc.time() - t0)[["elapsed"]], 1)
    cat(sprintf(">>> %-55s selesai (%.1f det)\n\n", s$label, elapsed))
}

total_elapsed <- round((proc.time() - total_start)[["elapsed"]], 1)
cat(strrep("=", 60), "\n")
cat(sprintf(" SEMUA STEP SELESAI — total %.1f detik\n", total_elapsed))
cat(strrep("=", 60), "\n")
