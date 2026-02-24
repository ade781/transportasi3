# ===================================================================
# GMM STEP 04 — PENUGASAN CLUSTER FINAL
# ===================================================================
# Tujuan : Menggunakan model GMM dengan K optimal (hasil step 03)
#          untuk menghasilkan penugasan cluster pada seluruh 168K
#          observasi. Menyimpan probabilitas keanggotaan (soft
#          assignment) dan label cluster hard (argmax).
#
# Input  : gmm/hasil/gmm_models.rds
#          gmm/hasil/optimal_k.txt
#          tj180_final.csv
# Output : gmm/hasil/gmm_model.rds           — model final
#          gmm/hasil/cluster_assignments.csv  — label cluster tiap baris
#          gmm/hasil/cluster_probabilities.csv — soft assignment probabilities
# ===================================================================

library(mclust, warn.conflicts = FALSE)
library(dplyr,  warn.conflicts = FALSE)
library(readr,  warn.conflicts = FALSE)

cat("\n", strrep("=", 60), "\n")
cat(" GMM STEP 04 — PENUGASAN CLUSTER FINAL\n")
cat(strrep("=", 60), "\n\n")

# --- [1] Load optimal K & model ---
cat("[1] Load model & K optimal\n")
K_opt      <- as.integer(readLines("gmm/hasil/optimal_k.txt"))
model_list <- readRDS("gmm/hasil/gmm_models.rds")
best_model <- model_list[[as.character(K_opt)]]
df         <- read_csv("tj180_final.csv", show_col_types = FALSE)

cat(sprintf("    K optimal    : %d\n",   K_opt))
cat(sprintf("    Tipe model   : %s\n",   best_model$modelName))
cat(sprintf("    Log-lik      : %.2f\n", best_model$loglik))
cat(sprintf("    BIC          : %.2f\n", best_model$bic))
cat(sprintf("    # Parameter  : %d\n\n", best_model$df))

# --- [2] Distribusi cluster ---
cat("[2] Distribusi penugasan cluster\n")
assignments <- best_model$classification
tbl         <- table(assignments)

for (cl in sort(as.integer(names(tbl)))) {
    pct <- 100 * tbl[[as.character(cl)]] / nrow(df)
    bar <- strrep("█", round(pct / 2))
    cat(sprintf("    Cluster %2d : %6s obs (%.1f%%)  %s\n",
                cl,
                format(tbl[[as.character(cl)]], big.mark = ","),
                pct, bar))
}

# --- [3] Ringkasan mixing proportions ---
cat("\n[3] Mixing proportions (π) per komponen Gaussian\n")
cat("    (π = bobot relatif tiap Gaussian dalam campuran)\n")
feat_names <- c("z_tapIn_hour","z_duration","z_n_trips","z_n_days_month")
for (k in seq_len(K_opt)) {
    means_k <- best_model$parameters$mean[, k]
    cat(sprintf("    Komponen %2d : π = %.4f", k, best_model$parameters$pro[k]))
    for (fi in seq_along(means_k)) {
        cat(sprintf("  | mean(%s) = %.4f", feat_names[fi], means_k[fi]))
    }
    cat("\n")
}

# --- [4] Soft assignment (probabilitas keanggotaan) ---
cat("\n[4] Soft assignment (probabilitas keanggotaan)\n")
prob_mat <- best_model$z    # n × K matrix
cat(sprintf("    Rata-rata max-prob (certainty) : %.4f\n",
            mean(apply(prob_mat, 1, max))))
cat(sprintf("    Obs dengan max-prob >= 0.90    : %d (%.1f%%)\n",
            sum(apply(prob_mat, 1, max) >= 0.90),
            100 * mean(apply(prob_mat, 1, max) >= 0.90)))
cat(sprintf("    Obs dengan max-prob < 0.60     : %d (%.1f%%) — ambigu\n",
            sum(apply(prob_mat, 1, max) < 0.60),
            100 * mean(apply(prob_mat, 1, max) < 0.60)))

# --- [5] Simpan output ---
cat("\n[5] Simpan output\n")
saveRDS(best_model, "gmm/hasil/gmm_model.rds")
cat("    gmm_model.rds\n")

assignments_df <- data.frame(
    obs_id  = seq_len(nrow(df)),
    cluster = as.integer(assignments)
) %>% cbind(df)
write_csv(assignments_df, "gmm/hasil/cluster_assignments.csv")
cat(sprintf("    cluster_assignments.csv (%s baris)\n",
            format(nrow(assignments_df), big.mark = ",")))

prob_df <- as.data.frame(prob_mat)
colnames(prob_df) <- paste0("prob_cl", seq_len(K_opt))
prob_df$cluster   <- as.integer(assignments)
write_csv(prob_df, "gmm/hasil/cluster_probabilities.csv")
cat(sprintf("    cluster_probabilities.csv (%d kolom prob)\n\n", K_opt))

cat(strrep("=", 60), "\n")
cat(" GMM STEP 04 SELESAI\n")
cat(strrep("=", 60), "\n\n")
