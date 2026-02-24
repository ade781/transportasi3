# ===================================================================
# VISUALISASI GMM — PROFIL CLUSTER (BAR CHART PERBANDINGAN)
# ===================================================================
# Tujuan : Membandingkan profil karakteristik antar cluster:
#          - Distribusi jumlah observasi per cluster
#          - Rata-rata jam tap-in per cluster
#          - Rata-rata durasi perjalanan per cluster
#          - Persentase commuter & weekend per cluster
# Input  : gmm/hasil/cluster_profiles.csv
# Output : gmm/visualisasi/plot_cluster_profiles.png
# ===================================================================

library(ggplot2, warn.conflicts = FALSE)
library(readr,   warn.conflicts = FALSE)
library(dplyr,   warn.conflicts = FALSE)
library(tidyr,   warn.conflicts = FALSE)
library(patchwork, warn.conflicts = FALSE)

cat("[viz_profil] Membuat plot profil cluster...\n")

profiles <- read_csv("gmm/hasil/cluster_profiles.csv", show_col_types = FALSE) %>%
    mutate(cluster_label = paste0("C", cluster, "\n", label))

pal <- RColorBrewer::brewer.pal(max(3, nrow(profiles)), "Set1")[seq_len(nrow(profiles))]

# Plot 1 — Distribusi jumlah observasi
p1 <- ggplot(profiles, aes(x = cluster_label, y = pct_obs, fill = cluster_label)) +
    geom_col(show.legend = FALSE) +
    geom_text(aes(label = paste0(pct_obs, "%")), vjust = -0.4, size = 3.5) +
    scale_fill_manual(values = pal) +
    labs(title = "Distribusi Observasi (%)", x = NULL, y = "Persentase") +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", size = 11),
          axis.text.x = element_text(size = 8))

# Plot 2 — Rata-rata jam tap-in
p2 <- ggplot(profiles, aes(x = cluster_label, y = mean_tapIn_hour, fill = cluster_label)) +
    geom_col(show.legend = FALSE) +
    geom_errorbar(aes(ymin = mean_tapIn_hour - sd_tapIn_hour,
                      ymax = mean_tapIn_hour + sd_tapIn_hour),
                  width = 0.3) +
    geom_text(aes(label = sprintf("%.1f", mean_tapIn_hour)), vjust = -0.4, size = 3.5) +
    scale_fill_manual(values = pal) +
    labs(title = "Rata-rata Jam Tap-In", x = NULL, y = "Jam (desimal)") +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", size = 11),
          axis.text.x = element_text(size = 8))

# Plot 3 — Rata-rata durasi
p3 <- ggplot(profiles, aes(x = cluster_label, y = mean_duration_min, fill = cluster_label)) +
    geom_col(show.legend = FALSE) +
    geom_errorbar(aes(ymin = mean_duration_min - sd_duration_min,
                      ymax = mean_duration_min + sd_duration_min),
                  width = 0.3) +
    geom_text(aes(label = sprintf("%.0f mnt", mean_duration_min)), vjust = -0.4, size = 3.5) +
    scale_fill_manual(values = pal) +
    labs(title = "Rata-rata Durasi Perjalanan", x = NULL, y = "Menit") +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", size = 11),
          axis.text.x = element_text(size = 8))

# Plot 4 — % Commuter vs Weekend
df_long <- profiles %>%
    select(cluster_label, pct_commuter, pct_weekend) %>%
    pivot_longer(cols = c(pct_commuter, pct_weekend),
                 names_to = "tipe",
                 values_to = "pct") %>%
    mutate(tipe = recode(tipe,
                         pct_commuter = "Commuter",
                         pct_weekend  = "Akhir Pekan"))

p4 <- ggplot(df_long, aes(x = cluster_label, y = pct, fill = tipe)) +
    geom_col(position = "dodge") +
    geom_text(aes(label = paste0(pct, "%")),
              position = position_dodge(width = 0.9), vjust = -0.4, size = 3) +
    scale_fill_manual(values = c("Commuter" = "#2C7BB6", "Akhir Pekan" = "#FF7F00"),
                      name = NULL) +
    labs(title = "Persentase Commuter & Akhir Pekan", x = NULL, y = "Persentase (%)") +
    theme_minimal(base_size = 11) +
    theme(plot.title   = element_text(face = "bold", size = 11),
          axis.text.x  = element_text(size = 8),
          legend.position = "top")

# Gabungkan 4 plot
combined <- (p1 | p2) / (p3 | p4) +
    plot_annotation(
        title    = "Profil Karakteristik Cluster GMM",
        subtitle = "Perbandingan antar cluster berdasarkan variabel utama",
        theme    = theme(plot.title    = element_text(face = "bold", size = 14),
                         plot.subtitle = element_text(color = "gray40"))
    )

ggsave("gmm/visualisasi/plot_cluster_profiles.png",
       plot = combined, width = 14, height = 9, dpi = 150)
cat("[viz_profil] Tersimpan: gmm/visualisasi/plot_cluster_profiles.png\n")
