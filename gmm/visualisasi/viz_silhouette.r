# ===================================================================
# VISUALISASI GMM — SILHOUETTE DETAIL PER K
# ===================================================================
# Tujuan : Menampilkan distribusi silhouette per cluster
#          untuk K optimal, dan kurva rata-rata silhouette K=2..10.
# Input  : gmm/hasil/evaluation_scores.csv
#          gmm/hasil/gmm_model.rds
#          tj180_final.csv
# Output : gmm/visualisasi/plot_silhouette.png
# ===================================================================

library(ggplot2,   warn.conflicts = FALSE)
library(readr,     warn.conflicts = FALSE)
library(dplyr,     warn.conflicts = FALSE)
library(patchwork, warn.conflicts = FALSE)
library(cluster,   warn.conflicts = FALSE)

cat("[viz_silhouette] Membuat plot silhouette...\n")

eval_df    <- read_csv("gmm/hasil/evaluation_scores.csv", show_col_types=FALSE)
K_opt      <- as.integer(readLines("gmm/hasil/optimal_k.txt"))
best_model <- readRDS("gmm/hasil/gmm_model.rds")
df         <- read_csv("tj180_final.csv", show_col_types=FALSE)

Xc <- as.matrix(df[, c("z_tapIn_hour","z_duration_minutes")])

# Panel 1 — Silhouette curve K=2..10
p1 <- ggplot(eval_df, aes(x = K, y = silhouette)) +
    geom_line(color="#FDAE61", linewidth=1.3) +
    geom_point(aes(color=(K==K_opt), size=(K==K_opt))) +
    scale_color_manual(values=c("FALSE"="#FDAE61","TRUE"="#D7191C"), guide="none") +
    scale_size_manual(values=c("FALSE"=3,"TRUE"=6), guide="none") +
    geom_hline(yintercept=0.25, linetype="dotted", color="gray60") +
    annotate("text", x=max(eval_df$K), y=0.27,
             label = "0.25 = threshold minimum kualitas", hjust=1, size=3, color="gray50") +
    geom_vline(xintercept=K_opt, linetype="dashed", color="#D7191C", alpha=0.7) +
    annotate("label", x=K_opt, y=max(eval_df$silhouette, na.rm=TRUE),
             label=paste0("K=",K_opt,"\noptimal"),
             color="#D7191C", fill="white", size=3.5, fontface="bold") +
    scale_x_continuous(breaks=eval_df$K) +
    labs(title="Rata-rata Silhouette per K",
         subtitle="Silhouette mengukur seberapa mirip observasi dengan klasternya\nvs klaster terdekat (1=sempurna, 0=ambigu, -1=salah klaster)",
         x="Jumlah Cluster (K)", y="Avg. Silhouette Coefficient") +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold", color="#FDAE61"))

# Panel 2 — Silhouette per cluster (K optimal, subsample)
cat("    Menghitung silhouette detail (n=5000)...\n")
set.seed(42)
idx_s  <- sample(nrow(Xc), min(5000, nrow(Xc)))
Xsamp  <- Xc[idx_s, ]
d_samp <- dist(Xsamp)
cl     <- best_model$classification[idx_s]
si     <- silhouette(cl, d_samp)

si_df <- as.data.frame(si[, 1:3])
colnames(si_df) <- c("cluster","neighbor","sil_width")
si_df$cluster <- factor(si_df$cluster)

sil_per_cl <- si_df %>%
    group_by(cluster) %>%
    summarise(mean_sil=round(mean(sil_width),4), n=n())

p2 <- ggplot(si_df, aes(x=cluster, y=sil_width, fill=cluster)) +
    geom_violin(trim=FALSE, alpha=0.6, show.legend=FALSE) +
    geom_boxplot(width=0.15, fill="white", outlier.shape=NA, show.legend=FALSE) +
    geom_hline(yintercept=0, linetype="dashed", color="#D7191C", linewidth=0.8) +
    geom_text(data=sil_per_cl,
              aes(x=cluster, y=max(si_df$sil_width)+0.05,
                  label=sprintf("avg=%.3f", mean_sil)),
              size=3.5, fontface="bold") +
    scale_fill_brewer(palette="Set1") +
    labs(title=paste0("Distribusi Silhouette per Cluster — K=", K_opt, " (n=5000 sample)"),
         subtitle="Garis merah = 0 (ambang kualitas minimum)",
         x="Cluster", y="Silhouette Width") +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold"))

final_plot <- p1 / p2 +
    plot_layout(heights=c(1,1.5)) +
    plot_annotation(
        title=paste0("GMM — Analisis Silhouette (K=", K_opt, " optimal)"),
        theme=theme(plot.title=element_text(face="bold",size=13))
    )

ggsave("gmm/visualisasi/plot_silhouette.png",
       plot=final_plot, width=14, height=12, dpi=150)
cat("[viz_silhouette] Tersimpan: gmm/visualisasi/plot_silhouette.png\n")
