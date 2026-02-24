# ===================================================================
# STEP 03 ARM — ANALISIS & INTERPRETASI RULES PER CLUSTER
# ===================================================================
# Tujuan : Menganalisis rules per cluster GMM, mengekstrak pola
#          bermakna, dan membandingkan antar cluster.
#
# Prasyarat : ARM step 02 sudah selesai (rules_per_cluster/ ada)
#
# Input  : arm/hasil/rules_per_cluster/rules_cluster_X.rds
#          arm/hasil/transactions_per_cluster/trans_cluster_X.rds
#          arm/hasil/arm_rules_all.csv
#          gmm/hasil/optimal_k.txt
#          gmm/hasil/cluster_profile.csv  (opsional, untuk label)
# Output : arm/hasil/top_rules_per_cluster.csv   — top rules per cluster
#          arm/hasil/item_freq_per_cluster.csv    — frekuensi item per cluster
#          arm/hasil/rules_by_lift_all.csv        — semua rules, sorted lift
# ===================================================================

library(arules, warn.conflicts = FALSE)
library(dplyr,  warn.conflicts = FALSE)
library(readr,  warn.conflicts = FALSE)

cat("\n", strrep("=", 60), "\n")
cat(" ARM STEP 03 — ANALISIS RULES PER CLUSTER\n")
cat(strrep("=", 60), "\n\n")

# --- [0] Baca K optimal ---
k_file <- "gmm/hasil/optimal_k.txt"
if (!file.exists(k_file)) {
    stop("File optimal_k.txt tidak ditemukan. Jalankan GMM step 05 lebih dulu.")
}
K_opt <- as.integer(trimws(readLines(k_file, warn = FALSE)[1]))
cat(sprintf("[0] K optimal : %d cluster\n\n", K_opt))

# Label cluster (opsional — dari profiling GMM step 05)
profile_path <- "gmm/hasil/cluster_profiles.csv"
if (file.exists(profile_path)) {
    cl_profile <- read_csv(profile_path, show_col_types = FALSE)
    # Cari kolom label: coba "label" atau "cluster_label"
    label_col <- intersect(c("label", "cluster_label"), names(cl_profile))
    if (length(label_col) > 0 && "cluster" %in% names(cl_profile)) {
        cl_labels <- setNames(cl_profile[[label_col[1]]], cl_profile$cluster)
    } else {
        cl_labels <- setNames(paste0("Cluster ", seq_len(K_opt)), seq_len(K_opt))
    }
} else {
    cl_labels <- setNames(paste0("Cluster ", seq_len(K_opt)), seq_len(K_opt))
}

# ===================================================================
# [LOOP] Analisis per cluster
# ===================================================================
all_top_rules  <- data.frame()
all_item_freq  <- data.frame()
all_rules_df   <- data.frame()

for (cl in seq_len(K_opt)) {

    cat(strrep("-", 55), "\n")
    cat(sprintf(" CLUSTER %d — %s\n", cl, cl_labels[as.character(cl)]))
    cat(strrep("-", 55), "\n")

    # Load rules
    rules_path <- sprintf("arm/hasil/rules_per_cluster/rules_cluster_%d.rds", cl)
    trans_path <- sprintf("arm/hasil/transactions_per_cluster/trans_cluster_%d.rds", cl)

    if (!file.exists(rules_path)) {
        cat(sprintf("  [SKIP] Rules tidak ditemukan: %s\n\n", rules_path))
        next
    }

    rules_obj <- readRDS(rules_path)
    cat(sprintf("  Total rules : %d\n", length(rules_obj)))

    # Load transaksi untuk item frequency
    if (file.exists(trans_path)) {
        trans     <- readRDS(trans_path)
        n_trans   <- length(trans)
        item_freq <- sort(itemFrequency(trans), decreasing = TRUE)
        if_df <- data.frame(
            cluster      = cl,
            cluster_label= cl_labels[as.character(cl)],
            rank         = seq_along(item_freq),
            corridorName = names(item_freq),
            support      = round(item_freq, 5),
            count        = round(item_freq * n_trans)
        )
        cat(sprintf("  Transaksi   : %d  |  Item unik: %d\n", n_trans, nrow(if_df)))
        cat("  Top 10 rute (item frequency):\n")
        print(head(if_df[, c("rank","corridorName","support","count")], 10),
              row.names = FALSE)
        all_item_freq <- bind_rows(all_item_freq, if_df)
    }

    # Rules menjadi data frame
    r_df <- as(rules_obj, "data.frame") %>%
        mutate(
            cluster       = cl,
            cluster_label = cl_labels[as.character(cl)],
            support       = round(support,    5),
            confidence    = round(confidence, 4),
            coverage      = round(coverage,   4),
            lift          = round(lift,        2),
            count         = as.integer(count),
            rule_len      = size(rules_obj)
        ) %>%
        arrange(desc(lift))

    # 3a Top 10 by lift
    cat("\n  Top 10 rules — LIFT ↓:\n")
    print(head(r_df[, c("rules","support","confidence","lift","count")], 10),
          row.names = FALSE)

    # 3b Top 5 by confidence
    cat("\n  Top 5 rules — CONFIDENCE ↓:\n")
    print(head(r_df %>% arrange(desc(confidence)) %>%
                   select(rules, support, confidence, lift, count), 5),
          row.names = FALSE)

    # 3c Distribusi panjang rule
    len_tbl <- r_df %>% count(rule_len) %>%
        mutate(pct = paste0(round(100 * n / sum(n), 1), "%"))
    cat("\n  Distribusi panjang rule:\n")
    print(len_tbl, row.names = FALSE)
    cat("\n")

    # Top rules terpilih (top 30 by lift)
    top30 <- head(r_df, 30)
    all_top_rules <- bind_rows(all_top_rules, top30)
    all_rules_df  <- bind_rows(all_rules_df,  r_df)
}

# ===================================================================
# [RINGKASAN LINTAS CLUSTER]
# ===================================================================
cat(strrep("=", 60), "\n")
cat(" RINGKASAN LINTAS CLUSTER\n")
cat(strrep("=", 60), "\n\n")

summary_tbl <- all_rules_df %>%
    group_by(cluster, cluster_label) %>%
    summarise(
        n_rules     = n(),
        med_support = round(median(support),    5),
        med_conf    = round(median(confidence), 4),
        med_lift    = round(median(lift),         2),
        max_lift    = round(max(lift),             2),
        n_2item     = sum(rule_len == 2),
        n_3item     = sum(rule_len == 3, na.rm = TRUE),
        .groups = "drop"
    )
cat("[Ringkasan per cluster]\n")
print(summary_tbl, row.names = FALSE)

# Rules yang muncul di banyak cluster (shared patterns)
cat("\n[Rules yang muncul di ≥ 2 cluster]\n")
shared_rules <- all_rules_df %>%
    group_by(rules) %>%
    summarise(
        n_cluster   = n_distinct(cluster),
        clusters    = paste(sort(unique(cluster)), collapse = ","),
        mean_lift   = round(mean(lift),        2),
        mean_conf   = round(mean(confidence), 4),
        .groups = "drop"
    ) %>%
    filter(n_cluster >= 2) %>%
    arrange(desc(n_cluster), desc(mean_lift))

if (nrow(shared_rules) > 0) {
    print(head(shared_rules, 20), row.names = FALSE)
} else {
    cat("  Tidak ada rules yang sama persis di ≥ 2 cluster (pola benar-benar berbeda).\n")
}

# ===================================================================
# [SIMPAN OUTPUT]
# ===================================================================
cat("\n[SIMPAN]\n")

write_csv(all_top_rules,  "arm/hasil/top_rules_per_cluster.csv")
cat(sprintf("    top_rules_per_cluster.csv  (%d rules)\n", nrow(all_top_rules)))

write_csv(all_rules_df,   "arm/hasil/rules_by_lift_all.csv")
cat(sprintf("    rules_by_lift_all.csv      (%d rules)\n", nrow(all_rules_df)))

if (nrow(all_item_freq) > 0) {
    write_csv(all_item_freq, "arm/hasil/item_freq_per_cluster.csv")
    cat(sprintf("    item_freq_per_cluster.csv  (%d baris)\n", nrow(all_item_freq)))
}

if (nrow(shared_rules) > 0) {
    write_csv(shared_rules,  "arm/hasil/shared_rules.csv")
    cat(sprintf("    shared_rules.csv           (%d rules dibagi ≥2 cluster)\n",
                nrow(shared_rules)))
}

cat("\n")
cat(strrep("=", 60), "\n")
cat(" ARM STEP 03 SELESAI\n")
cat(strrep("=", 60), "\n\n")
