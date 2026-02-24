# ===================================================================
# ARM STEP 01 — PEMBANGUNAN DATASET TRANSAKSI (PER CLUSTER)
# ===================================================================
# Tujuan : Membangun dataset transaksi dari data_clean.csv dan
#          menggabungkan dengan hasil cluster GMM. Setiap transaksi
#          = kumpulan rute unik (corridorName) yang digunakan oleh
#          satu penumpang (payCardID) dalam satu hari.
#
# Cluster GMM memberikan konteks segmentasi:
#   → ARM per cluster = pola rute DALAM segmen perilaku tertentu
#
# Input  : data_preparation/csv_outputs/data_clean.csv
#          gmm/hasil/cluster_labeled.csv
# Output : arm/hasil/arm_dataset_all.csv              — semua transaksi + cluster
#          arm/hasil/arm_transactions_all.rds          — objek transactions (semua)
#          arm/hasil/transactions_per_cluster/         — satu .rds per cluster
# ===================================================================

library(dplyr,   warn.conflicts = FALSE)
library(tidyr,   warn.conflicts = FALSE)
library(readr,   warn.conflicts = FALSE)
library(arules,  warn.conflicts = FALSE)

cat("\n", strrep("=", 60), "\n")
cat(" ARM STEP 01 — DATASET TRANSAKSI PER CLUSTER\n")
cat(strrep("=", 60), "\n\n")

# --- [1] Load data ---
cat("[1] Load data\n")
df_clean   <- read_csv("data_preparation/csv_outputs/data_clean.csv",
                       show_col_types = FALSE)
df_cluster <- read_csv("gmm/hasil/cluster_labeled.csv",
                       show_col_types = FALSE) %>%
    select(cluster, label)
cat(sprintf("    data_clean      : %s baris\n", format(nrow(df_clean), big.mark=",")))
cat(sprintf("    cluster_labeled : %s baris\n\n", format(nrow(df_cluster), big.mark=",")))

# Gabungkan cluster ke data_clean (row-by-row, sama urutan)
stopifnot(nrow(df_clean) == nrow(df_cluster))
df_clean$cluster       <- df_cluster$cluster
df_clean$cluster_label <- df_cluster$label

K_opt      <- max(df_clean$cluster)
cat(sprintf("    K optimal (GMM) : %d cluster\n", K_opt))
K_labels   <- df_clean %>%
    distinct(cluster, cluster_label) %>%
    arrange(cluster)
for (i in seq_len(nrow(K_labels))) {
    cat(sprintf("      C%d = %s\n", K_labels$cluster[i], K_labels$cluster_label[i]))
}

# --- [2] Statistik koridor ---
cat("\n[2] Statistik corridorName\n")
n_corridor <- length(unique(df_clean$corridorName[!is.na(df_clean$corridorName)]))
cat(sprintf("    Unique corridorName : %d rute\n", n_corridor))
cat(sprintf("    Missing             : %d baris\n", sum(is.na(df_clean$corridorName))))

# --- [3] Bangun transaksi ---
cat("\n[3] Bangun transaksi: payCardID × date → set of corridorName\n")

trans_df <- df_clean %>%
    filter(!is.na(corridorName), corridorName != "") %>%
    group_by(payCardID, date, cluster, cluster_label) %>%
    summarise(
        items       = paste(sort(unique(corridorName)), collapse = "|"),
        n_corridors = n_distinct(corridorName),
        .groups     = "drop"
    ) %>%
    mutate(transID = paste0("T", row_number()))

cat(sprintf("\n    Total transaksi sesudah group: %s\n",
            format(nrow(trans_df), big.mark = ",")))
for (i in seq_len(nrow(K_labels))) {
    cl   <- K_labels$cluster[i]
    lbl  <- K_labels$cluster_label[i]
    n_cl <- sum(trans_df$cluster == cl)
    cat(sprintf("    C%d (%s): %s transaksi\n", cl, lbl, format(n_cl, big.mark=",")))
}

# Filter transaksi ≥ 2 item
n_before <- nrow(trans_df)
trans_df  <- trans_df %>% filter(n_corridors >= 2)
cat(sprintf("\n    Setelah filter ≥2 item: %s transaksi (%s dibuang)\n",
            format(nrow(trans_df), big.mark=","),
            format(n_before - nrow(trans_df), big.mark=",")))

# --- [4] Format panjang untuk CSV ---
cat("\n[4] Simpan format panjang\n")
long_df <- trans_df %>%
    separate_rows(items, sep = "\\|") %>%
    rename(item = items) %>%
    select(transID, cluster, cluster_label, item)

dir.create("arm/hasil", recursive = TRUE, showWarnings = FALSE)
write_csv(long_df, "arm/hasil/arm_dataset_all.csv")
cat(sprintf("    arm_dataset_all.csv (%s baris)\n", format(nrow(long_df), big.mark=",")))

# --- [5] Buat objek transactions (arules) ---
cat("\n[5] Buat objek transactions (arules)\n")

# SEMUA cluster
trans_list_all <- split(long_df$item, long_df$transID)
trans_all      <- as(trans_list_all, "transactions")
saveRDS(trans_all, "arm/hasil/arm_transactions_all.rds")
cat(sprintf("    arm_transactions_all.rds — %d transaksi, %d item unik\n",
            length(trans_all), length(itemLabels(trans_all))))

# PER CLUSTER
dir.create("arm/hasil/transactions_per_cluster", recursive = TRUE, showWarnings = FALSE)
for (cl in sort(unique(trans_df$cluster))) {
    lbl   <- K_labels$cluster_label[K_labels$cluster == cl]
    sub   <- long_df %>% filter(cluster == cl)
    tlist <- split(sub$item, sub$transID)
    trans <- as(tlist, "transactions")
    fname <- sprintf("arm/hasil/transactions_per_cluster/trans_cluster_%d.rds", cl)
    saveRDS(trans, fname)
    cat(sprintf("    C%d %-30s: %d trans, %d item → %s\n",
                cl, paste0("(",lbl,")"),
                length(trans), length(itemLabels(trans)),
                basename(fname)))
}

cat("\n")
cat(strrep("=", 60), "\n")
cat(" ARM STEP 01 SELESAI\n")
cat(strrep("=", 60), "\n\n")

