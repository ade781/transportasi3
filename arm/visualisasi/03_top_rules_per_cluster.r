# ===================================================================
# ARM VISUALISASI — 03 Top Rules Per Cluster (Top 10 Each)
# ===================================================================
# Heatmap/bullet chart menunjukkan top 10 rules per cluster
# dengan metrics (lift, confidence) untuk perbandingan
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)
library(tidyr)

cat("\n[VIZ] 03 Top Rules Per Cluster\n")

# Load
rules_all <- read_csv("arm/hasil/rules_by_lift_all.csv", show_col_types = FALSE)
profile   <- read_csv("gmm/hasil/cluster_profiles.csv", show_col_types = FALSE)

# Join labels
rules_labeled <- rules_all %>%
    left_join(profile %>% select(cluster, label), by = "cluster") %>%
    filter(cluster %in% c(2, 3, 5))  # Hanya cluster dengan rules

# Top 10 per cluster
top_rules_per_cluster <- rules_labeled %>%
    group_by(cluster, label) %>%
    slice_max(lift, n = 10, with_ties = FALSE) %>%
    ungroup() %>%
    group_by(cluster) %>%
    mutate(rank = row_number()) %>%
    ungroup()

# Plot 1: Lollipop chart — Top 10 lift per cluster (faceted)
p1 <- ggplot(top_rules_per_cluster, aes(x = reorder(rules, lift), y = lift, color = factor(cluster))) +
    geom_segment(aes(xend = rules, yend = 0), size = 0.8, alpha = 0.7) +
    geom_point(size = 3, alpha = 0.8) +
    geom_text(aes(label = sprintf("%.1f", lift)), hjust = -0.3, size = 2.5) +
    facet_wrap(~ label, scales = "free", ncol = 1, nrow = 3) +
    coord_flip() +
    scale_color_brewer(palette = "Set2", name = "Cluster") +
    labs(
        title = "Top 10 Association Rules Per Cluster (by Lift)",
        subtitle = "Setiap cluster menunjukkan berbagai pola unik",
        x = "Rule (LHS => RHS)",
        y = "Lift"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "blue"),
        axis.text.y = element_text(size = 7),
        strip.text = element_text(face = "bold", size = 11)
    )

png("arm/visualisasi/plot_top10_rules_per_cluster.png", width = 1000, height = 1200, res = 120)
print(p1)
dev.off()

cat("    ✓ plot_top10_rules_per_cluster.png\n\n")

# Plot 2: Heatmap — Lift values across top rules (matrix view)
top_rules_matrix <- top_rules_per_cluster %>%
    select(cluster, label, rank, lift) %>%
    mutate(
        rule_id = paste0(label, "_R", rank)
    ) %>%
    pivot_wider(names_from = rule_id, values_from = lift, values_fill = 0)

cat("    ✓ Top rules extracted per cluster\n\n")
