# ===================================================================
# VISUALISASI GMM — KURVA EVALUASI (BIC, SILHOUETTE, KOMPOSIT)
# ===================================================================
# Tujuan : Menampilkan kurva BIC, silhouette, entropy, dan skor
#          komposit untuk K=2..10. Memperlihatkan bagaimana K optimal
#          dipilih berdasarkan multi-kriteria (bukan hanya max BIC).
# Input  : gmm/hasil/evaluation_scores.csv
#          gmm/hasil/optimal_k.txt
# Output : gmm/visualisasi/plot_bic_curve.png
# ===================================================================

library(ggplot2,   warn.conflicts = FALSE)
library(readr,     warn.conflicts = FALSE)
library(dplyr,     warn.conflicts = FALSE)
library(patchwork, warn.conflicts = FALSE)

cat("[viz_bic] Membuat kurva BIC & evaluasi cluster...\n")

eval_df <- read_csv("gmm/hasil/evaluation_scores.csv", show_col_types = FALSE)
K_opt   <- as.integer(readLines("gmm/hasil/optimal_k.txt"))

# Normalisasi BIC untuk visualisasi (0..1)
eval_df <- eval_df %>%
    mutate(
        bic_norm = (BIC - min(BIC, na.rm=TRUE)) /
                   (max(BIC, na.rm=TRUE) - min(BIC, na.rm=TRUE))
    )

col_opt  <- "#D7191C"
col_main <- "#2C7BB6"

# Panel 1 — BIC curve (raw values)
p1 <- ggplot(eval_df, aes(x = K, y = BIC)) +
    geom_line(color = col_main, linewidth = 1.3) +
    geom_point(aes(color = (K == K_opt), size = (K == K_opt))) +
    scale_color_manual(values = c("FALSE"=col_main, "TRUE"=col_opt), guide="none") +
    scale_size_manual(values  = c("FALSE"=3,        "TRUE"=6),       guide="none") +
    geom_vline(xintercept = K_opt, linetype="dashed", color=col_opt, alpha=0.6) +
    annotate("label", x=K_opt, y=max(eval_df$BIC, na.rm=TRUE),
             label=paste0("K=", K_opt, "\n(optimal)"),
             color=col_opt, fill="white", size=3.5, fontface="bold") +
    scale_x_continuous(breaks = eval_df$K) +
    labs(title="BIC per K", subtitle="Lebih tinggi = model lebih baik",
         x="Jumlah Cluster (K)", y="BIC") +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold", color=col_main))

# Panel 2 — Delta BIC (marginal improvement)
delta_df <- eval_df %>%
    filter(!is.na(BIC_delta)) %>%
    mutate(diminishing = BIC_delta < lag(BIC_delta, default=BIC_delta[1]))

p2 <- ggplot(delta_df, aes(x = K, y = BIC_delta,
                            fill = ifelse(BIC_delta > 0,"positif","negatif"))) +
    geom_col(show.legend=FALSE, alpha=0.8) +
    scale_fill_manual(values=c("positif"="#1A9641","negatif"=col_opt)) +
    geom_vline(xintercept = K_opt, linetype="dashed", color=col_opt, alpha=0.6) +
    scale_x_continuous(breaks = delta_df$K) +
    labs(title="ΔBIC (peningkatan marginal)", subtitle="Positif = masih ada keuntungan menambah K",
         x="K", y="ΔBIC") +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold", color="#1A9641"))

# Panel 3 — Silhouette
p3 <- ggplot(eval_df, aes(x = K, y = silhouette)) +
    geom_line(color="#FDAE61", linewidth=1.3) +
    geom_point(aes(color=(K==K_opt), size=(K==K_opt))) +
    scale_color_manual(values=c("FALSE"="#FDAE61","TRUE"=col_opt), guide="none") +
    scale_size_manual(values=c("FALSE"=3,"TRUE"=6), guide="none") +
    geom_hline(yintercept=0.25, linetype="dotted", color="gray50") +
    annotate("text", x=max(eval_df$K), y=0.27,
             label="0.25 (threshold cukup baik)", hjust=1, color="gray50", size=3) +
    geom_vline(xintercept=K_opt, linetype="dashed", color=col_opt, alpha=0.6) +
    scale_x_continuous(breaks=eval_df$K) +
    labs(title="Silhouette Coefficient", subtitle="Lebih tinggi = cluster lebih kompak & terpisah",
         x="K", y="Avg. Silhouette") +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold", color="#FDAE61"))

# Panel 4 — Composite score
p4 <- ggplot(eval_df, aes(x = K, y = composite_score)) +
    geom_col(aes(fill=(K==K_opt)), show.legend=FALSE, alpha=0.85) +
    scale_fill_manual(values=c("FALSE"="#ABDDA4","TRUE"=col_opt)) +
    geom_vline(xintercept=K_opt, linetype="dashed", color=col_opt, alpha=0.6) +
    annotate("label", x=K_opt, y=max(eval_df$composite_score, na.rm=TRUE),
             label=paste0("K=", K_opt), color=col_opt, fill="white",
             size=4, fontface="bold") +
    scale_x_continuous(breaks=eval_df$K) +
    labs(title="Skor Komposit (BIC 40% + Silhouette 40% + Entropy 20%)",
         subtitle=paste0("K=", K_opt, " dipilih sebagai K optimal"),
         x="K", y="Skor Komposit [0-1]") +
    theme_minimal(base_size=11) +
    theme(plot.title=element_text(face="bold"))

final_plot <- (p1 + p2) / (p3 + p4) +
    plot_annotation(
        title    = "GMM — Evaluasi Jumlah Cluster (K=2..10)",
        subtitle = paste0(
            "Fitur clustering: z_tapIn_hour & z_duration_minutes | ",
            "K optimal = ", K_opt, " dipilih berdasarkan multi-kriteria"
        ),
        theme=theme(
            plot.title=element_text(face="bold", size=14),
            plot.subtitle=element_text(color="gray40", size=10)
        )
    )

ggsave("gmm/visualisasi/plot_bic_curve.png",
       plot=final_plot, width=14, height=10, dpi=150)
cat("[viz_bic] Tersimpan: gmm/visualisasi/plot_bic_curve.png\n")
