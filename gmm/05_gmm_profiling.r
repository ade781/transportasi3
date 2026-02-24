# ===================================================================
# GMM STEP 05 — PROFILING & LABELING CLUSTER
# ===================================================================
# Tujuan : Menganalisis karakteristik tiap cluster GMM menggunakan
#          SEMUA fitur — termasuk is_weekend dan is_commuter yang
#          tidak dipakai saat training, serta fitur asli dari
#          data_clean.csv (sebelum normalisasi).
#
#   Variabel analisis:
#     - z_tapIn_hour, z_duration_minutes  : fitur clustering
#     - tapIn_hour, duration_minutes      : nilai asli (interpretable)
#     - is_weekend, is_commuter           : karakteristik perilaku
#     - corridorName, payCardType         : info transit
#     - n_trips, n_days_month             : frekuensi penggunaan
#
# Input  : gmm/hasil/cluster_assignments.csv
#          data_preparation/csv_outputs/data_clean.csv
# Output : gmm/hasil/cluster_profiles.csv  — profil statistik
#          gmm/hasil/cluster_labeled.csv   — data lengkap + label
# ===================================================================

library(dplyr,  warn.conflicts = FALSE)
library(readr,  warn.conflicts = FALSE)

cat("\n", strrep("=", 60), "\n")
cat(" GMM STEP 05 — PROFILING & LABELING CLUSTER\n")
cat(strrep("=", 60), "\n\n")

# --- [1] Load data ---
cat("[1] Load data\n")
assignments <- read_csv("gmm/hasil/cluster_assignments.csv",
                        show_col_types = FALSE)
data_clean  <- read_csv("data_preparation/csv_outputs/data_clean.csv",
                        show_col_types = FALSE)

cat(sprintf("    cluster_assignments : %s baris\n",
            format(nrow(assignments), big.mark = ",")))
cat(sprintf("    data_clean          : %s baris\n",
            format(nrow(data_clean),  big.mark = ",")))

# --- [2] Gabungkan cluster ke data asli ---
cat("\n[2] Gabungkan label cluster ke data asli\n")
data_labeled <- data_clean %>%
    mutate(
        cluster             = assignments$cluster,
        z_tapIn_hour        = assignments$z_tapIn_hour,
        z_duration_minutes  = assignments$z_duration_minutes,
        z_n_trips           = assignments$z_n_trips,
        z_n_days_month      = assignments$z_n_days_month
    )
K_opt <- max(data_labeled$cluster, na.rm = TRUE)
cat(sprintf("    K optimal     : %d cluster\n\n", K_opt))

# --- [3] Profil statistik per cluster ---
cat("[3] Hitung profil statistik lengkap per cluster\n")

profiles <- data_labeled %>%
    group_by(cluster) %>%
    summarise(
        n_obs              = n(),
        pct_obs            = round(100 * n() / nrow(data_labeled), 2),

        # Fitur clustering (z-score)
        mean_z_tapIn       = round(mean(z_tapIn_hour,       na.rm = TRUE), 4),
        mean_z_duration    = round(mean(z_duration_minutes, na.rm = TRUE), 4),
        mean_z_n_trips     = round(mean(z_n_trips,          na.rm = TRUE), 4),
        mean_z_n_days      = round(mean(z_n_days_month,     na.rm = TRUE), 4),

        # Nilai asli
        mean_tapIn_hour    = round(mean(tapIn_hour,         na.rm = TRUE), 2),
        sd_tapIn_hour      = round(sd(tapIn_hour,           na.rm = TRUE), 2),
        mean_duration_min  = round(mean(duration_minutes,   na.rm = TRUE), 2),
        sd_duration_min    = round(sd(duration_minutes,     na.rm = TRUE), 2),

        # Perilaku
        pct_weekend        = round(100 * mean(is_weekend,   na.rm = TRUE), 2),
        pct_commuter       = round(100 * mean(is_commuter,  na.rm = TRUE), 2),
        mean_n_trips       = round(mean(n_trips,            na.rm = TRUE), 2),
        mean_n_days_month  = round(mean(n_days_month,       na.rm = TRUE), 2),

        # Dominan corridor
        top_corridor       = names(sort(table(corridorName), decreasing = TRUE))[1],

        .groups = "drop"
    ) %>%
    arrange(cluster)

cat("\n    Profil singkat:\n")
for (i in seq_len(nrow(profiles))) {
    p <- profiles[i, ]
    cat(sprintf("    Cluster %2d : %6s obs (%.1f%%)\n",
                p$cluster, format(p$n_obs, big.mark=","), p$pct_obs))
    cat(sprintf("               jam rata2=%.1f±%.1f | durasi=%.1f±%.1f mnt\n",
                p$mean_tapIn_hour, p$sd_tapIn_hour,
                p$mean_duration_min, p$sd_duration_min))
    cat(sprintf("               %.0f%% weekend | %.0f%% commuter\n\n",
                p$pct_weekend, p$pct_commuter))
}

# --- [4] Pelabelan semantik automatis ---
cat("[4] Label semantik cluster\n")
cat("    (Berdasarkan mean_tapIn_hour, pct_commuter, pct_weekend)\n\n")

profiles <- profiles %>%
    mutate(
        label = case_when(
            # Penumpang sangat jarang (n_days << median)
            mean_n_days_month < 8
                ~ "Penumpang Kasual",
            # Penumpang intensitas trips tinggi per hari
            mean_n_trips >= 3.5
                ~ "Penumpang Intensif",
            # Weekend traveler
            pct_weekend >= 60
                ~ "Penumpang Akhir Pekan",
            # Commuter berdasarkan jam
            pct_commuter >= 75 & mean_tapIn_hour < 7.5
                ~ "Commuter Pagi Dini",
            pct_commuter >= 75 & mean_tapIn_hour >= 7.5 & mean_tapIn_hour <= 10
                ~ "Commuter Pagi",
            pct_commuter >= 75 & mean_tapIn_hour >= 15
                ~ "Commuter Sore",
            pct_commuter >= 75 & mean_tapIn_hour > 10 & mean_tapIn_hour < 15
                ~ "Commuter Siang",
            pct_commuter < 50 & mean_tapIn_hour <= 9
                ~ "Penumpang Pagi Non-Reguler",
            pct_commuter < 50 & mean_tapIn_hour >= 15
                ~ "Penumpang Sore Non-Reguler",
            pct_commuter < 50
                ~ "Penumpang Siang Non-Reguler",
            TRUE
                ~ paste0("Cluster ", cluster)
        )
    )

for (i in seq_len(nrow(profiles))) {
    p <- profiles[i, ]
    cat(sprintf("    Cluster %2d → [%s]\n", p$cluster, p$label))
    cat(sprintf("      %s obs (%.1f%%) | tapIn=%.1f jam | durasi=%.1f mnt\n",
                format(p$n_obs, big.mark=","), p$pct_obs,
                p$mean_tapIn_hour, p$mean_duration_min))
    cat(sprintf("      %+.0f%% commuter | %+.0f%% weekend\n\n",
                p$pct_commuter, p$pct_weekend))
}

# Gabungkan label ke data_labeled
label_map    <- profiles %>% select(cluster, label)
data_labeled <- data_labeled %>% left_join(label_map, by = "cluster")

# --- [5] Simpan output ---
cat("[5] Simpan output\n")
write_csv(profiles,     "gmm/hasil/cluster_profiles.csv")
cat("    cluster_profiles.csv\n")

write_csv(data_labeled, "gmm/hasil/cluster_labeled.csv")
cat(sprintf("    cluster_labeled.csv (%s baris × %d kolom)\n\n",
            format(nrow(data_labeled), big.mark = ","), ncol(data_labeled)))

cat(strrep("=", 60), "\n")
cat(" GMM STEP 05 SELESAI\n")
cat(strrep("=", 60), "\n\n")
