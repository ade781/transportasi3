# ===================================================================
# ARM VISUALISASI — 02 Rules Scatter: Lift vs Confidence by Cluster
# ===================================================================
# Scatter plot menunjukkan setiap rule dalam 2D space (lift × confidence)
# berwarna by cluster — membuktikan rules berbeda per cluster
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)
library(ggrepel)

cat("\n[VIZ] 02 Scatter: Lift vs Confidence Per Cluster\n")

# Load
rules_all <- read_csv("arm/hasil/rules_by_lift_all.csv", show_col_types = FALSE)
profile   <- read_csv("gmm/hasil/cluster_profiles.csv", show_col_types = FALSE)

# Join labels
rules_labeled <- rules_all %>%
    left_join(profile %>% select(cluster, label), by = "cluster")

# Plot: Scatter lift × confidence
p <- ggplot(rules_labeled, aes(x = confidence, y = lift, color = factor(cluster), size = support)) +
    geom_point(alpha = 0.6, shape = 16) +
    geom_vline(xintercept = 0.5, linetype = "dashed", color = "gray50", size = 0.5) +
    geom_hline(yintercept = 10, linetype = "dashed", color = "gray50", size = 0.5) +
    facet_wrap(~ label, scales = "free", ncol = 3) +
    scale_color_brewer(palette = "Set2", name = "Cluster") +
    scale_size_continuous(name = "Support", breaks = c(0.001, 0.01, 0.05, 0.1)) +
    scale_y_log10() +
    labs(
        title = "Association Rules: Lift vs Confidence (PER CLUSTER)",
        subtitle = "Setiap panel = cluster yang berbeda | Ukuran bubble = support",
        x = "Confidence",
        y = "Lift (log scale)",
        caption = "Titik lebih jauh ke kanan & atas = rules lebih baik"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "blue"),
        panel.border = element_rect(fill = NA, color = "gray80"),
        strip.text = element_text(face = "bold", size = 10)
    )

png("arm/visualisasi/plot_lift_confidence_by_cluster.png", width = 1400, height = 900, res = 120)
print(p)
dev.off()

cat("    ✓ plot_lift_confidence_by_cluster.png\n\n")
