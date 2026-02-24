# ===================================================================
# RUN ALL — GMM PIPELINE (5 STEPS)
# ===================================================================
# Menjalankan seluruh tahapan GMM secara berurutan.
# Jalankan dari root direktori proyek:
#   Rscript gmm/run_all_gmm.r
# ===================================================================

cat(strrep("=", 60), "\n")
cat(" GMM PIPELINE — START\n")
cat(strrep("=", 60), "\n\n")

steps <- list(
    list(file = "gmm/01_data_understanding.r", label = "01_data_understanding.r"),
    list(file = "gmm/02_gmm_fitting.r",        label = "02_gmm_fitting.r       "),
    list(file = "gmm/03_gmm_evaluation.r",     label = "03_gmm_evaluation.r    "),
    list(file = "gmm/04_gmm_assignment.r",     label = "04_gmm_assignment.r    "),
    list(file = "gmm/05_gmm_profiling.r",      label = "05_gmm_profiling.r     ")
)

total_start <- proc.time()

for (s in steps) {
    t0 <- proc.time()
    source(s$file, echo = FALSE)
    elapsed <- round((proc.time() - t0)[["elapsed"]], 1)
    cat(sprintf(">>> %-40s selesai (%.1f det)\n\n", s$label, elapsed))
}

total_elapsed <- round((proc.time() - total_start)[["elapsed"]], 1)
cat(strrep("=", 60), "\n")
cat(sprintf(" SEMUA STEP SELESAI — total %.1f detik\n", total_elapsed))
cat(strrep("=", 60), "\n")

