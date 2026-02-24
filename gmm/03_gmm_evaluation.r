# ===================================================================
# GMM STEP 03 — EVALUASI MODEL & SELEKSI K OPTIMAL
# ===================================================================
# Tujuan : Mengevaluasi kualitas setiap model GMM (K=2..12) menggunakan
#          tiga kriteria independen:
#
#   1. BIC (Bayesian Information Criterion)
#      → Lebih tinggi = lebih baik. Cari titik elbow (penurunan
#        keuntungan marginal) alih-alih nilai maksimum yang mungkin
#        terus naik.
#
#   2. Silhouette Coefficient (subsample n=5000)
#      → Rentang [-1, 1]. Nilai lebih tinggi = cluster lebih kompak
#        dan terpisah. Digunakan sebagai validasi eksternal.
#
#   3. Entropy Klasifikasi
#      → Entropy rendah = tiap titik punya cluster yang jelas
#        (probabilitas tinggi di satu cluster). Entropy ideal < 0.2.
#
# Input  : gmm/hasil/gmm_models.rds
#          gmm/hasil/bic_scores.csv
#          tj180_final.csv
# Output : gmm/hasil/evaluation_scores.csv  — skor semua kriteria
#          gmm/hasil/optimal_k.txt          — keputusan K optimal
# ===================================================================

library(mclust,  warn.conflicts = FALSE)
library(cluster, warn.conflicts = FALSE)
library(dplyr,   warn.conflicts = FALSE)
library(readr,   warn.conflicts = FALSE)

cat("\n", strrep("=", 60), "\n")
cat(" GMM STEP 03 — EVALUASI MODEL & SELEKSI K OPTIMAL\n")
cat(strrep("=", 60), "\n\n")

# --- [1] Load data ---
cat("[1] Load model dan data\n")
model_list <- readRDS("gmm/hasil/gmm_models.rds")
bic_df     <- read_csv("gmm/hasil/bic_scores.csv", show_col_types = FALSE)
df         <- read_csv("tj180_final.csv",           show_col_types = FALSE)

Xc <- as.matrix(df[, c("z_tapIn_hour","z_duration_minutes","z_n_trips","z_n_days_month")])
K_values <- as.integer(names(model_list))
cat(sprintf("    Model tersedia : K = %s\n", paste(K_values, collapse=", ")))
cat(sprintf("    Total data     : %s baris\n\n", format(nrow(Xc), big.mark=",")))

# --- [2] BIC delta & elbow analysis ---
cat("[2] Analisis BIC — delta marginal (metode elbow)\n")
bic_vals <- bic_df$BIC
names(bic_vals) <- bic_df$K

delta_bic  <- diff(bic_vals)
delta2_bic <- diff(delta_bic)   # percepatan (second derivative)

cat(sprintf("    %-5s  %-12s  %-12s  %-12s\n",
            "K", "BIC", "ΔBIC", "Δ²BIC"))
cat("    ", strrep("-", 46), "\n", sep = "")
for (i in seq_along(K_values)) {
    k   <- K_values[i]
    bic <- bic_vals[i]
    d1  <- if (i > 1) delta_bic[i-1]  else NA
    d2  <- if (i > 2) delta2_bic[i-2] else NA
    cat(sprintf("    K=%-2d  %12.2f  %12s  %12s\n",
                k, bic,
                if (is.na(d1)) "—" else format(round(d1, 2), big.mark=","),
                if (is.na(d2)) "—" else format(round(d2, 2), big.mark=",")))
}

# --- [3] Silhouette coefficient ---
cat("\n[3] Silhouette coefficient (subsample n=5000)\n")
cat("    [sampai selesai — mungkin butuh beberapa menit]\n")

set.seed(42)
n_sil  <- min(5000, nrow(Xc))
idx_s  <- sample(nrow(Xc), n_sil)
Xsamp  <- Xc[idx_s, ]
d_samp <- dist(Xsamp)

sil_scores <- sapply(K_values, function(k) {
    m <- model_list[[as.character(k)]]
    if (is.null(m)) return(NA)
    cl <- m$classification[idx_s]
    if (length(unique(cl)) < 2) return(NA)
    si <- silhouette(cl, d_samp)
    round(mean(si[, 3]), 4)
})
names(sil_scores) <- K_values

for (i in seq_along(K_values)) {
    cat(sprintf("    K=%-2d  silhouette = %.4f\n", K_values[i], sil_scores[i]))
}

# --- [4] Entropy klasifikasi ---
cat("\n[4] Entropy klasifikasi rata-rata\n")
cat("    (Entropy rendah → penugasan cluster lebih pasti)\n")

compute_entropy <- function(z) {
    # z: matrix n × K — probabilitas keanggotaan cluster
    # entropy per baris: -sum(p * log(p+eps))
    eps <- 1e-10
    ent <- -rowSums(z * log(z + eps))
    round(mean(ent), 4)
}

entropy_scores <- sapply(K_values, function(k) {
    m <- model_list[[as.character(k)]]
    if (is.null(m) || is.null(m$z)) return(NA)
    compute_entropy(m$z)
})
names(entropy_scores) <- K_values

for (i in seq_along(K_values)) {
    cat(sprintf("    K=%-2d  entropy = %.4f  (%s)\n",
                K_values[i], entropy_scores[i],
                ifelse(entropy_scores[i] < 0.3,
                       "baik — cluster cukup terpisah",
                       ifelse(entropy_scores[i] < 0.6,
                              "cukup",
                              "tinggi — cluster banyak overlap"))))
}

# --- [5] Skor komposit & seleksi K ---
cat("\n[5] Skor komposit & seleksi K optimal\n")

# Normalisasi 0..1
normalize <- function(x) {
    r <- range(x, na.rm = TRUE)
    if (diff(r) == 0) return(rep(0.5, length(x)))
    (x - r[1]) / diff(r)
}

bic_norm   <- normalize(bic_vals)
sil_norm   <- normalize(sil_scores)
ent_norm   <- 1 - normalize(entropy_scores)   # lower entropy = better

# Bobot: BIC 40%, silhouette 40%, entropy 20%
composite  <- 0.40 * bic_norm + 0.40 * sil_norm + 0.20 * ent_norm

eval_df <- data.frame(
    K              = K_values,
    BIC            = round(bic_vals, 2),
    BIC_delta      = c(NA, round(delta_bic, 2)),
    silhouette     = sil_scores,
    entropy        = entropy_scores,
    composite_score = round(composite, 4)
) %>% arrange(K)

cat("\n    Tabel evaluasi lengkap:\n")
print(as.data.frame(eval_df), row.names = FALSE)

K_opt <- eval_df$K[which.max(eval_df$composite_score)]
BIC_opt <- eval_df$BIC[eval_df$K == K_opt]
Sil_opt <- eval_df$silhouette[eval_df$K == K_opt]

cat(sprintf("\n    ✓ K OPTIMAL = %d\n", K_opt))
cat(sprintf("      BIC        = %.2f\n", BIC_opt))
cat(sprintf("      Silhouette = %.4f\n", Sil_opt))
cat(sprintf("      Model type = %s\n\n",
            model_list[[as.character(K_opt)]]$modelName))

# --- [6] Simpan output ---
cat("[6] Simpan output\n")
write_csv(eval_df, "gmm/hasil/evaluation_scores.csv")
cat("    evaluation_scores.csv\n")

writeLines(as.character(K_opt), "gmm/hasil/optimal_k.txt")
cat(sprintf("    optimal_k.txt  (K=%d)\n\n", K_opt))

cat(strrep("=", 60), "\n")
cat(" GMM STEP 03 SELESAI\n")
cat(strrep("=", 60), "\n\n")
