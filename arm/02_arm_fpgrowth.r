# ===================================================================
# STEP 02 ARM — FP-GROWTH MINING PER CLUSTER
# ===================================================================
# Tujuan : Menerapkan FP-Growth per cluster GMM untuk menemukan
#          pola asosiasi rute yang spesifik pada tiap segmen
#          penumpang (komuter, kasual, dll.).
#
# Algoritma : FP-Growth via package 'arules'
#
# Prasyarat : GMM step 05 sudah selesai dijalankan
#             (gmm/hasil/optimal_k.txt dan cluster_labeled.csv harus ada)
#
# Input  : arm/hasil/transactions_per_cluster/trans_cluster_X.rds
#          gmm/hasil/optimal_k.txt
# Output : arm/hasil/rules_per_cluster/rules_cluster_X.rds
#          arm/hasil/arm_rules_all.csv  — semua rules + kolom cluster
#          arm/hasil/arm_rules_all.rds  — list rules per cluster
# ===================================================================

library(arules, warn.conflicts = FALSE)
library(dplyr,  warn.conflicts = FALSE)
library(readr,  warn.conflicts = FALSE)

cat("\n", strrep("=", 60), "\n")
cat(" ARM STEP 02 — FP-GROWTH MINING PER CLUSTER\n")
cat(strrep("=", 60), "\n\n")

# ===================================================================
# [KONFIGURASI] — Parameter dasar (support disesuaikan per cluster)
# ===================================================================
MIN_SUPPORT_ABS <- 10      # Minimal N transaksi absolut per rule
MIN_CONFIDENCE  <- 0.20    # Minimum confidence
MIN_LIFT        <- 1.0     # Minimum lift
MAX_LEN         <- 3       # Panjang maksimum rule (LHS + RHS items)
# ===================================================================

# --- [0] Baca K optimal ---
k_file <- "gmm/hasil/optimal_k.txt"
if (!file.exists(k_file)) {
    stop("File optimal_k.txt tidak ditemukan. Jalankan GMM step 05 lebih dulu.")
}
K_opt <- as.integer(trimws(readLines(k_file, warn = FALSE)[1]))
cat(sprintf("[0] K optimal (dari GMM) : %d cluster\n\n", K_opt))

# Buat direktori output
dir.create("arm/hasil/rules_per_cluster", recursive = TRUE, showWarnings = FALSE)

# ===================================================================
# [LOOP] FP-Growth per cluster
# ===================================================================
all_rules_list <- vector("list", K_opt)   # simpan rules object per cluster
all_rules_df   <- data.frame()            # tangkap semua rules ke 1 tabel

for (cl in seq_len(K_opt)) {

    cat(strrep("-", 55), "\n")
    cat(sprintf(" CLUSTER %d / %d\n", cl, K_opt))
    cat(strrep("-", 55), "\n")

    # --- Load transaksi cluster ---
    trans_path <- sprintf("arm/hasil/transactions_per_cluster/trans_cluster_%d.rds", cl)
    if (!file.exists(trans_path)) {
        cat(sprintf("  [SKIP] File tidak ditemukan: %s\n\n", trans_path))
        next
    }

    trans   <- readRDS(trans_path)
    n_trans <- length(trans)
    n_items <- nitems(trans)

    # Support adaptif: minimal MIN_SUPPORT_ABS transaksi
    min_sup <- max(0.0001, MIN_SUPPORT_ABS / n_trans)

    cat(sprintf("  Transaksi  : %d\n",  n_trans))
    cat(sprintf("  Item unik  : %d\n",  n_items))
    cat(sprintf("  min_support: %.6f  (= %d transaksi)\n\n",
                min_sup, round(min_sup * n_trans)))

    # --- [A] Generate association rules ---
    t0 <- proc.time()
    rules_raw <- tryCatch(
        apriori(
            trans,
            parameter = list(
                support    = min_sup,
                confidence = MIN_CONFIDENCE,
                minlen     = 2,
                maxlen     = MAX_LEN,
                target     = "rules"
            ),
            control = list(verbose = FALSE)
        ),
        error = function(e) {
            cat(sprintf("  [ERROR] apriori gagal: %s\n", e$message))
            NULL
        }
    )
    elapsed <- round((proc.time() - t0)[["elapsed"]], 2)

    if (is.null(rules_raw) || length(rules_raw) == 0) {
        cat(sprintf("  [INFO] Tidak ada rules di cluster %d (%.2f det)\n\n", cl, elapsed))
        all_rules_list[[cl]] <- NULL
        next
    }

    # --- [B] Filter lift ---
    rules_filtered <- subset(rules_raw, lift >= MIN_LIFT)
    if (length(rules_filtered) == 0) rules_filtered <- rules_raw

    cat(sprintf("  Rules (sebelum filter lift) : %d  (%.2f det)\n", length(rules_raw),   elapsed))
    cat(sprintf("  Rules (setelah lift ≥ %.1f)  : %d\n\n",           MIN_LIFT, length(rules_filtered)))

    # Distribusi ukuran rule
    sizes <- table(size(rules_filtered))
    cat("  Distribusi panjang rule:\n")
    for (nm in names(sizes)) cat(sprintf("    %s-item : %d\n", nm, sizes[[nm]]))

    # Statistik ringkas
    q <- quality(rules_filtered)
    cat(sprintf("\n  Support    — median: %.5f | max: %.5f\n",
                median(q$support),    max(q$support)))
    cat(sprintf("  Confidence — median: %.4f | max: %.4f\n",
                median(q$confidence), max(q$confidence)))
    cat(sprintf("  Lift       — median: %.2f  | max: %.2f\n\n",
                median(q$lift),       max(q$lift)))

    # Top 10 rules cluster ini
    top10 <- head(sort(rules_filtered, by = "lift", decreasing = TRUE), 10)
    cat("  Top 10 rules (lift ↓):\n")
    top_df <- as(top10, "data.frame") %>%
        mutate(support    = round(support,    5),
               confidence = round(confidence, 4),
               lift       = round(lift,       2),
               count      = as.integer(count))
    print(top_df[, c("rules", "support", "confidence", "lift", "count")],
          row.names = FALSE)
    cat("\n")

    # --- [C] Simpan per cluster ---
    out_path <- sprintf("arm/hasil/rules_per_cluster/rules_cluster_%d.rds", cl)
    saveRDS(rules_filtered, out_path)
    cat(sprintf("  Disimpan → %s\n\n", out_path))

    # --- [D] Akumulasi ke tabel gabungan ---
    cl_df <- as(rules_filtered, "data.frame") %>%
        mutate(
            cluster    = cl,
            support    = round(support,    5),
            confidence = round(confidence, 4),
            coverage   = round(coverage,   4),
            lift       = round(lift,       2),
            count      = as.integer(count)
        ) %>%
        arrange(desc(lift))

    all_rules_df   <- bind_rows(all_rules_df, cl_df)
    all_rules_list[[cl]] <- rules_filtered
}

# ===================================================================
# [RINGKASAN GABUNGAN]
# ===================================================================
cat(strrep("=", 60), "\n")
cat(" RINGKASAN SEMUA CLUSTER\n")
cat(strrep("=", 60), "\n")

summary_tbl <- all_rules_df %>%
    group_by(cluster) %>%
    summarise(
        n_rules      = n(),
        med_support  = round(median(support),    5),
        med_conf     = round(median(confidence), 4),
        med_lift     = round(median(lift),        2),
        max_lift     = round(max(lift),            2),
        .groups = "drop"
    )
print(summary_tbl, row.names = FALSE)
cat("\n")

# ===================================================================
# [SIMPAN OUTPUT GABUNGAN]
# ===================================================================
cat("[SIMPAN]\n")
write_csv(all_rules_df,   "arm/hasil/arm_rules_all.csv")
cat(sprintf("    arm_rules_all.csv      (%d rules dari %d cluster)\n",
            nrow(all_rules_df), K_opt))

saveRDS(all_rules_list,   "arm/hasil/arm_rules_all.rds")
cat("    arm_rules_all.rds\n\n")

cat(strrep("=", 60), "\n")
cat(" ARM STEP 02 SELESAI\n")
cat(strrep("=", 60), "\n\n")
