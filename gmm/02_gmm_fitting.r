# ===================================================================
# GMM STEP 02 — FITTING MODEL GMM (K=2..12)
# ===================================================================
# Tujuan : Melatih Gaussian Mixture Model untuk rentang K=2 hingga
#          K=12. Setiap K diuji dengan empat tipe model kovarians
#          (EII, VII, EEE, VVV) untuk menemukan model terbaik per K.
#
# FITUR INPUT  : z_tapIn_hour, z_duration_minutes,
#                z_n_trips, z_n_days_month  (4 fitur KONTINU)
#   Catatan    : is_weekend dan is_commuter sengaja DIKECUALIKAN
#                karena merupakan variabel biner yang melanggar
#                asumsi distribusi Gaussian pada GMM.
#
# Tipe kovarians yang diuji:
#   EII : Spherical, equal volume & shape (paling sederhana)
#   VII : Spherical, variable volume
#   EEE : Ellipsoidal, equal volume/shape/orientation
#   VVV : Ellipsoidal, variable semua parameter (paling fleksibel)
#
# Input  : tj180_final.csv
# Output : gmm/hasil/bic_scores.csv      — skor BIC tiap K & model
#          gmm/hasil/bic_all_models.csv  — semua K × tipe model
#          gmm/hasil/gmm_models.rds      — semua model K=2..12
# ===================================================================

library(mclust, warn.conflicts = FALSE)
library(dplyr,  warn.conflicts = FALSE)
library(readr,  warn.conflicts = FALSE)

cat("\n", strrep("=", 60), "\n")
cat(" GMM STEP 02 — FITTING MODEL GMM (K = 2..12)\n")
cat(strrep("=", 60), "\n\n")

# --- [1] Load data & ekstrak fitur kontinu ---
cat("[1] Load data & ekstrak fitur GMM\n")
df <- read_csv("tj180_final.csv", show_col_types = FALSE)

# HANYA gunakan 4 fitur kontinu
Xc <- as.matrix(df[, c("z_tapIn_hour","z_duration_minutes","z_n_trips","z_n_days_month")])
cat(sprintf("    Total observasi  : %s\n", format(nrow(Xc), big.mark = ",")))
cat(sprintf("    Fitur GMM (4)    : z_tapIn_hour, z_duration_minutes, z_n_trips, z_n_days_month\n"))
cat(sprintf("    Fitur dikecualikan: is_weekend, is_commuter (biner)\n\n"))

# --- [2] Definisi parameter pencarian ---
K_range    <- 2:12
MODEL_NAMES <- c("EII", "VII", "EEE", "VVV")
cat(sprintf("[2] Parameter pencarian\n"))
cat(sprintf("    Rentang K      : %d hingga %d (%d nilai K)\n", min(K_range), max(K_range), length(K_range)))
cat(sprintf("    Tipe model     : %s\n\n", paste(MODEL_NAMES, collapse = ", ")))

# --- [3] Loop fitting ---
cat("[3] Proses fitting GMM\n")
cat(sprintf("    %-5s  %-6s  %-8s  %-12s\n",
            "K", "Model", "Log-lik", "BIC"))
cat("    ", strrep("-", 40), "\n", sep = "")

set.seed(42)
bic_records <- list()
model_list  <- list()

for (k in K_range) {
    best_bic   <- -Inf
    best_model <- NULL
    best_type  <- NA

    for (mtype in MODEL_NAMES) {
        m <- tryCatch(
            Mclust(Xc, G = k, modelNames = mtype, verbose = FALSE),
            error = function(e) NULL
        )
        if (is.null(m)) next

        if (m$bic > best_bic) {
            best_bic   <- m$bic
            best_model <- m
            best_type  <- mtype
        }

        bic_records[[length(bic_records) + 1]] <- data.frame(
            K         = k,
            ModelType = mtype,
            BIC       = round(m$bic,    2),
            LogLik    = round(m$loglik, 2),
            nParam    = m$df
        )
    }

    model_list[[as.character(k)]] <- best_model
    cat(sprintf("    K=%-2d  %-6s  %10.2f  %12.2f\n",
                k, best_type, best_model$loglik, best_model$bic))
}

# --- [4] Ringkasan BIC per K ---
cat("\n[4] Ringkasan BIC terbaik per K\n")
bic_df   <- bind_rows(bic_records)
best_per_k <- bic_df %>%
    group_by(K) %>%
    slice_max(BIC, n = 1) %>%
    ungroup() %>%
    arrange(K) %>%
    mutate(
        delta_BIC = round(BIC - lag(BIC), 2),
        pct_improvement = round(100 * (BIC - lag(BIC)) / abs(lag(BIC)), 2)
    )

cat("\n")
print(as.data.frame(best_per_k), row.names = FALSE)

# --- [5] Simpan output ---
cat("\n[5] Simpan output\n")
bic_best_save <- best_per_k %>% select(K, ModelType, BIC, LogLik, nParam)
write_csv(bic_best_save, "gmm/hasil/bic_scores.csv")
write_csv(bic_df,        "gmm/hasil/bic_all_models.csv")
saveRDS(model_list,       "gmm/hasil/gmm_models.rds")

cat(sprintf("    bic_scores.csv   (best model per K=%d..%d)\n",
            min(K_range), max(K_range)))
cat(sprintf("    bic_all_models.csv (%d baris — semua K × tipe model)\n",
            nrow(bic_df)))
cat(sprintf("    gmm_models.rds   (%d model tersimpan)\n\n", length(model_list)))

cat(strrep("=", 60), "\n")
cat(" GMM STEP 02 SELESAI\n")
cat(strrep("=", 60), "\n\n")
