# ===================================================================
# VISUALISASI GMM — SCATTER PLOT CLUSTER
# ===================================================================
# Tujuan : Menampilkan distribusi observasi pada ruang fitur GMM
#          (z_tapIn_hour × z_duration_minutes), diwarnai berdasarkan
#          label cluster, dan menunjukkan perbedaan pola akhir pekan
#          vs hari kerja.
# Input  : gmm/hasil/cluster_assignments.csv
#          gmm/hasil/cluster_profiles.csv
#          gmm/hasil/gmm_model.rds
# Output : gmm/visualisasi/plot_cluster_scatter.png
# ===================================================================

library(ggplot2,   warn.conflicts = FALSE)
library(readr,     warn.conflicts = FALSE)
library(dplyr,     warn.conflicts = FALSE)
library(patchwork, warn.conflicts = FALSE)

cat("[viz_cluster] Membuat scatter plot cluster...\n")

df         <- read_csv("gmm/hasil/cluster_assignments.csv", show_col_types=FALSE)
profiles   <- read_csv("gmm/hasil/cluster_profiles.csv",    show_col_types=FALSE)
best_model <- readRDS("gmm/hasil/gmm_model.rds")
K_opt      <- max(df$cluster)

# Sampel 10.000 titik
set.seed(42)
df_s <- df %>%
    left_join(profiles %>% select(cluster, label), by="cluster") %>%
    mutate(cluster_label = paste0("C",cluster,": ",label)) %>%
    slice_sample(n=min(10000, nrow(df)))

pal <- RColorBrewer::brewer.pal(max(3, K_opt), "Set1")[seq_len(K_opt)]

# Panel 1 — Scatter + cluster color
p1 <- ggplot(df_s, aes(x=z_tapIn_hour, y=z_duration_minutes,
                        color=factor(cluster))) +
    geom_point(alpha=0.35, size=0.8) +
    stat_ellipse(aes(group=factor(cluster)), type="norm",
                 level=0.75, linetype="solid", linewidth=1.2) +
    scale_color_manual(values=pal, name="Cluster") +
    labs(title="Scatter Cluster GMM",
         subtitle=paste0("K=",K_opt," cluster | Ellips = 75% confidence | N=10K sample"),
         x="z_tapIn_hour (jam tap-in, z-score)",
         y="z_duration_minutes (durasi, z-score)") +
    guides(color=guide_legend(override.aes=list(alpha=1, size=3))) +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold"),
          legend.position="right")

# Panel 2 — Colored by is_weekend
p2 <- ggplot(df_s, aes(x=z_tapIn_hour, y=z_duration_minutes,
                        color=factor(is_weekend))) +
    geom_point(alpha=0.3, size=0.8) +
    scale_color_manual(values=c("0"="#2C7BB6","1"="#D7191C"),
                       labels=c("0"="Hari Kerja","1"="Akhir Pekan"),
                       name="") +
    labs(title="Berdasarkan Hari",
         subtitle="Biru=Hari Kerja | Merah=Akhir Pekan\n(bukan fitur GMM, hanya untuk analisis)",
         x="z_tapIn_hour", y="z_duration_minutes") +
    guides(color=guide_legend(override.aes=list(alpha=1, size=3))) +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold"), legend.position="bottom")

# Panel 3 — Colored by is_commuter
p3 <- ggplot(df_s, aes(x=z_tapIn_hour, y=z_duration_minutes,
                        color=factor(is_commuter))) +
    geom_point(alpha=0.3, size=0.8) +
    scale_color_manual(values=c("0"="#FDAE61","1"="#1A9641"),
                       labels=c("0"="Non-Commuter","1"="Commuter"),
                       name="") +
    labs(title="Berdasarkan Status Commuter",
         subtitle="Hijau=Commuter | Oranye=Non-Commuter\n(bukan fitur GMM, hanya untuk analisis)",
         x="z_tapIn_hour", y="z_duration_minutes") +
    guides(color=guide_legend(override.aes=list(alpha=1, size=3))) +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold"), legend.position="bottom")

# Panel 4 — Label cluster
p4 <- ggplot(df_s, aes(x=z_tapIn_hour, y=z_duration_minutes,
                        color=factor(cluster))) +
    geom_point(alpha=0.3, size=0.7) +
    stat_ellipse(aes(group=factor(cluster)), type="norm", level=0.75,
                 linewidth=1.0, linetype="dashed") +
    ggrepel::geom_label_repel(
        data = profiles %>%
            mutate(cluster_label=paste0("C",cluster,"\n",label)),
        aes(x=mean_z_tapIn, y=mean_z_duration, label=cluster_label),
        size=3, fill="white", alpha=0.9, color="black",
        max.overlaps=Inf, box.padding=0.5, inherit.aes=FALSE
    ) +
    scale_color_manual(values=pal) +
    guides(color="none") +
    labs(title="Label Semantik per Cluster",
         subtitle="Titik pusat = centroid tiap cluster",
         x="z_tapIn_hour", y="z_duration_minutes") +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold"))

final_plot <- (p1 + p4) / (p2 + p3) +
    plot_annotation(
        title    = paste0("GMM Cluster — Scatter Plot (K=", K_opt, ")"),
        subtitle = "Fitur clustering: z_tapIn_hour × z_duration_minutes",
        theme = theme(plot.title=element_text(face="bold",size=14),
                      plot.subtitle=element_text(color="gray40",size=10))
    )

ggsave("gmm/visualisasi/plot_cluster_scatter.png",
       plot=final_plot, width=14, height=12, dpi=150)
cat("[viz_cluster] Tersimpan: gmm/visualisasi/plot_cluster_scatter.png\n")


