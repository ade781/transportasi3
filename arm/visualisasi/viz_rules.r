# ===================================================================
# VISUALISASI ARM — SCATTER PLOT RULES (Support × Confidence × Lift)
# ===================================================================
# Tujuan : Menampilkan distribusi rules dalam ruang Support ×
#          Confidence, dengan ukuran titik merepresentasikan Lift.
#          Berguna untuk memilih rules yang berkualitas tinggi.
# Input  : arm/hasil/rules_by_lift.csv
# Output : arm/visualisasi/plot_rules_scatter.png
# ===================================================================

library(ggplot2, warn.conflicts = FALSE)
library(readr,   warn.conflicts = FALSE)
library(dplyr,   warn.conflicts = FALSE)

cat("[viz_rules] Membuat scatter plot rules...\n")

rules_df <- read_csv("arm/hasil/rules_by_lift.csv",
                     show_col_types = FALSE)

cat(sprintf("    Jumlah rules: %d\n", nrow(rules_df)))

# Batasi ke 500 rules teratas (by lift) agar tidak terlalu padat
rules_plot <- rules_df %>%
    arrange(desc(lift)) %>%
    head(500)

p <- ggplot(rules_plot,
            aes(x = support, y = confidence,
                size = lift, color = lift)) +
    geom_point(alpha = 0.6) +
    scale_color_gradient(low = "#ABDDA4", high = "#D7191C",
                         name = "Lift") +
    scale_size_continuous(range = c(1, 8), guide = "none") +
    scale_x_continuous(labels = scales::percent_format(accuracy = 0.1)) +
    scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
    geom_hline(yintercept = 0.7, linetype = "dashed",
               color = "gray50", linewidth = 0.5) +
    annotate("text", x = max(rules_plot$support) * 0.95,
             y = 0.72, label = "confidence = 70%",
             hjust = 1, color = "gray50", size = 3.5) +
    labs(
        title    = "Distribusi Rules ARM: Support × Confidence",
        subtitle = paste0("Ukuran titik = Lift  |  n = ",
                          nrow(rules_plot), " rules teratas"),
        x        = "Support",
        y        = "Confidence"
    ) +
    theme_minimal(base_size = 13) +
    theme(
        plot.title    = element_text(face = "bold"),
        plot.subtitle = element_text(color = "gray40"),
        panel.grid.minor = element_blank()
    )

ggsave("arm/visualisasi/plot_rules_scatter.png",
       plot = p, width = 10, height = 7, dpi = 150)
cat("[viz_rules] Tersimpan: arm/visualisasi/plot_rules_scatter.png\n")
