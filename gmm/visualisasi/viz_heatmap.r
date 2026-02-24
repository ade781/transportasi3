# ===================================================================
# VISUALISASI GMM — HEATMAP PROFIL CLUSTER
# ===================================================================
# Tujuan : Menampilkan karakteristik setiap cluster secara ringkas
#          dalam bentuk heatmap dinormalisasi, sehingga perbedaan
#          antar cluster terlihat jelas.
# Input  : gmm/hasil/cluster_profiles.csv
# Output : gmm/visualisasi/plot_heatmap.png
# ===================================================================

library(ggplot2,   warn.conflicts = FALSE)
library(readr,     warn.conflicts = FALSE)
library(dplyr,     warn.conflicts = FALSE)
library(tidyr,     warn.conflicts = FALSE)
library(patchwork, warn.conflicts = FALSE)

cat("[viz_heatmap] Membuat heatmap profil cluster...\n")

profiles <- read_csv("gmm/hasil/cluster_profiles.csv", show_col_types=FALSE)
K_opt    <- nrow(profiles)

# Kolom numerik yang akan divisualisasikan
num_cols <- c("mean_tapIn_hour","mean_duration_min",
              "pct_weekend","pct_commuter",
              "mean_n_trips","mean_n_days_month")

labels_indo <- c(
    mean_tapIn_hour   = "Jam Tap-In\nRata-rata",
    mean_duration_min = "Durasi\nPerjalanan (mnt)",
    pct_weekend       = "% Akhir\nPekan",
    pct_commuter      = "% Commuter",
    mean_n_trips      = "Rata-rata\nTrip/Bulan",
    mean_n_days_month = "Hari Aktif\n/Bulan"
)

# Normalisasi tiap kolom ke 0..1 (untuk heatmap)
profiles_norm <- profiles %>%
    select(cluster, label, all_of(num_cols)) %>%
    mutate(cluster_label = paste0("C", cluster, ": ", label)) %>%
    mutate(across(all_of(num_cols), ~ (.x - min(.x)) / (max(.x) - min(.x))))

# Long format
heat_df <- profiles_norm %>%
    select(cluster_label, all_of(num_cols)) %>%
    pivot_longer(-cluster_label, names_to = "metric", values_to = "norm_val") %>%
    mutate(metric = recode(metric, !!!labels_indo))

# Nilai asli untuk anotasi
raw_df <- profiles %>%
    select(cluster, label, all_of(num_cols)) %>%
    mutate(cluster_label = paste0("C", cluster, ": ", label)) %>%
    select(cluster_label, all_of(num_cols)) %>%
    pivot_longer(-cluster_label, names_to = "metric", values_to = "raw_val") %>%
    mutate(
        metric      = recode(metric, !!!labels_indo),
        label_text  = case_when(
            grepl("Jam",   metric) ~ sprintf("%.1f", raw_val),
            grepl("Durasi",metric) ~ sprintf("%.0f mnt", raw_val),
            grepl("%",     metric) ~ sprintf("%.0f%%", raw_val),
            TRUE                   ~ sprintf("%.1f", raw_val)
        )
    )

combined_df <- left_join(heat_df, raw_df, by=c("cluster_label","metric"))

# Panel 1 — Heatmap
p1 <- ggplot(combined_df,
             aes(x=metric, y=cluster_label, fill=norm_val)) +
    geom_tile(color="white", linewidth=0.8) +
    geom_text(aes(label=label_text), size=3.2, color="black") +
    scale_fill_gradient2(low="#2C7BB6", mid="#FFFFBF", high="#D7191C",
                         midpoint=0.5, limits=c(0,1),
                         name="Nilai\nNormal (0-1)") +
    labs(title="Heatmap Profil Cluster",
         subtitle="Warna merah = nilai tinggi | Biru = nilai rendah\nNilai di kotak = nilai asli",
         x=NULL, y=NULL) +
    theme_minimal(base_size=11) +
    theme(
        plot.title     = element_text(face="bold"),
        axis.text.x    = element_text(angle=0, hjust=0.5, size=9),
        axis.text.y    = element_text(size=9),
        legend.position = "right"
    )

# Panel 2 — Radar/spider style summary: bar per metric
p2 <- profiles %>%
    mutate(cluster_label = paste0("C",cluster,": ",label)) %>%
    select(cluster_label, pct_obs, mean_tapIn_hour, pct_commuter, pct_weekend) %>%
    pivot_longer(-cluster_label, names_to="metric", values_to="value") %>%
    mutate(metric = recode(metric,
                           pct_obs="Proporsi\nCluster (%)",
                           mean_tapIn_hour="Jam Tap-In",
                           pct_commuter="% Commuter",
                           pct_weekend="% Weekend")) %>%
    ggplot(aes(x=cluster_label, y=value,
               fill=cluster_label)) +
    geom_col(show.legend=FALSE, alpha=0.8) +
    geom_text(aes(label=round(value,1)), vjust=-0.3, size=2.8) +
    scale_fill_brewer(palette="Set1") +
    facet_wrap(~metric, scales="free_y", ncol=4) +
    labs(title="Perbandingan Metrik Kunci per Cluster",
         x=NULL, y=NULL) +
    theme_minimal(base_size=10) +
    theme(
        plot.title   = element_text(face="bold"),
        axis.text.x  = element_text(angle=45, hjust=1, size=7),
        strip.text   = element_text(face="bold")
    )

final_plot <- p1 / p2 +
    plot_layout(heights=c(1.5,1)) +
    plot_annotation(
        title    = paste0("GMM — Profil Cluster Lengkap (K=",K_opt,")"),
        subtitle = "Analisis karakteristik penumpang TransJakarta per cluster",
        theme=theme(plot.title=element_text(face="bold",size=13),
                    plot.subtitle=element_text(color="gray40"))
    )

ggsave("gmm/visualisasi/plot_heatmap.png",
       plot=final_plot, width=14, height=12, dpi=150)
cat("[viz_heatmap] Tersimpan: gmm/visualisasi/plot_heatmap.png\n")
