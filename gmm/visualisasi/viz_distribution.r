# ===================================================================
# VISUALISASI GMM — DISTRIBUSI FITUR (DATA UNDERSTANDING)
# ===================================================================
# Tujuan : Menampilkan distribusi dari seluruh 4 fitur pada dataset
#          tj180_final.csv. Memperlihatkan mengapa fitur biner
#          tidak cocok untuk GMM (bukan distribusi bell-curve).
# Input  : tj180_final.csv
# Output : gmm/visualisasi/plot_feature_distributions.png
# ===================================================================

library(ggplot2,   warn.conflicts = FALSE)
library(readr,     warn.conflicts = FALSE)
library(dplyr,     warn.conflicts = FALSE)
library(tidyr,     warn.conflicts = FALSE)
library(patchwork, warn.conflicts = FALSE)

cat("[viz_distribution] Membuat plot distribusi fitur...\n")

df <- read_csv("tj180_final.csv", show_col_types = FALSE)

pal_main <- "#2C7BB6"
pal_warn <- "#D7191C"

# Panel 1 — z_tapIn_hour: histogram + density
p1 <- ggplot(df, aes(x = z_tapIn_hour)) +
    geom_histogram(aes(y = after_stat(density)),
                   bins = 60, fill = pal_main, alpha = 0.7, color = "white") +
    geom_density(color = pal_warn, linewidth = 1.2) +
    labs(
        title   = "z_tapIn_hour",
        subtitle = "Distribusi jam tap-in (z-score)\nMencerminkan pola rush-hour pagi & sore",
        x = "z-score", y = "Densitas"
    ) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", color = pal_main))

# Panel 2 — z_duration_minutes: histogram + density
p2 <- ggplot(df, aes(x = z_duration_minutes)) +
    geom_histogram(aes(y = after_stat(density)),
                   bins = 60, fill = "#1A9641", alpha = 0.7, color = "white") +
    geom_density(color = pal_warn, linewidth = 1.2) +
    labs(
        title    = "z_duration_minutes",
        subtitle = "Distribusi durasi perjalanan (z-score)\nMencerminkan jarak dan pola perjalanan",
        x = "z-score", y = "Densitas"
    ) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", color = "#1A9641"))

# Panel 3 — is_weekend: bar chart (biner)
weekend_df <- data.frame(
    kategori = c("Hari Kerja (0)", "Akhir Pekan (1)"),
    pct      = c(100 * mean(df$is_weekend == 0), 100 * mean(df$is_weekend == 1))
)
p3 <- ggplot(weekend_df, aes(x = kategori, y = pct, fill = kategori)) +
    geom_col(show.legend = FALSE, alpha = 0.85) +
    geom_text(aes(label = sprintf("%.1f%%", pct)), vjust = -0.4, size = 4) +
    scale_fill_manual(values = c("#ABDDA4","#FDAE61")) +
    scale_y_continuous(limits = c(0, 105)) +
    labs(
        title    = "is_weekend (BINER)",
        subtitle = "Distribusi biner — TIDAK sesuai asumsi Gaussian.\nDigunakan sebagai variabel profiling.",
        x = NULL, y = "Persentase (%)"
    ) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", color = "#FDAE61"))

# Panel 4 — is_commuter: bar chart (biner)
commuter_df <- data.frame(
    kategori = c("Non-Commuter (0)", "Commuter (1)"),
    pct      = c(100 * mean(df$is_commuter == 0), 100 * mean(df$is_commuter == 1))
)
p4 <- ggplot(commuter_df, aes(x = kategori, y = pct, fill = kategori)) +
    geom_col(show.legend = FALSE, alpha = 0.85) +
    geom_text(aes(label = sprintf("%.1f%%", pct)), vjust = -0.4, size = 4) +
    scale_fill_manual(values = c("#D7191C","#2B83BA")) +
    scale_y_continuous(limits = c(0, 105)) +
    labs(
        title    = "is_commuter (BINER)",
        subtitle = "Distribusi biner — TIDAK sesuai asumsi Gaussian.\nDigunakan sebagai variabel profiling.",
        x = NULL, y = "Persentase (%)"
    ) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", color = "#2B83BA"))

# Panel 5 — 2D scatter continuous features (sample)
set.seed(42)
df_samp <- df %>% slice_sample(n = 10000)
p5 <- ggplot(df_samp, aes(x = z_tapIn_hour, y = z_duration_minutes)) +
    geom_hex(bins = 40) +
    scale_fill_viridis_c(name = "Count", option = "plasma") +
    labs(
        title    = "Scatter Fitur Kontinu (n=10K sample)",
        subtitle = "z_tapIn_hour × z_duration_minutes\nPotensi struktur multi-klaster terlihat dari kerapatan",
        x = "z_tapIn_hour", y = "z_duration_minutes"
    ) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold"))

# Panel 6 — Korelasi heatmap
cor_df <- as.data.frame(
    reshape2::melt(round(cor(df), 3))
)
p6 <- ggplot(cor_df, aes(x = Var1, y = Var2, fill = value)) +
    geom_tile(color = "white") +
    geom_text(aes(label = value), size = 3.5, color = "black") +
    scale_fill_gradient2(low = "#D7191C", mid = "white", high = "#2C7BB6",
                         midpoint = 0, limits = c(-1, 1), name = "r") +
    labs(title = "Matriks Korelasi", subtitle = "Pearson r antar semua fitur",
         x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(axis.text.x = element_text(angle=45, hjust=1),
          plot.title = element_text(face="bold"))

# Susun layout 2 × 3
final_plot <- (p1 + p2) / (p3 + p4) / (p5 + p6) +
    plot_annotation(
        title    = "GMM — Pemahaman Data: Distribusi & Korelasi Fitur",
        subtitle = paste0(
            "Dataset : ", format(nrow(df), big.mark=","), " observasi × 4 fitur\n",
            "Keputusan : z_tapIn_hour & z_duration_minutes digunakan untuk GMM; ",
            "is_weekend & is_commuter untuk profiling"
        ),
        theme = theme(
            plot.title    = element_text(face = "bold", size = 14),
            plot.subtitle = element_text(color = "gray40", size = 10)
        )
    )

ggsave("gmm/visualisasi/plot_feature_distributions.png",
       plot = final_plot, width = 14, height = 14, dpi = 150)
cat("[viz_distribution] Tersimpan: gmm/visualisasi/plot_feature_distributions.png\n")
