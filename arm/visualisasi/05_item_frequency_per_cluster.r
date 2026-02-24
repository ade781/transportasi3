# ===================================================================
# ARM VISUALISASI — 05 Item Frequency Per Cluster
# ===================================================================
# Menampilkan top corridors (items) yang paling sering muncul per cluster
# Ini membuktikan bahwa setiap cluster punya pola perjalanan yang BERBEDA
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)

cat("\n[VIZ] 05 Top Item Frequency Per Cluster\n")

# Load
item_freq <- read_csv("arm/hasil/item_freq_per_cluster.csv", show_col_types = FALSE)

# Top 10 per cluster
top_items_per_cluster <- item_freq %>%
    group_by(cluster, cluster_label) %>%
    slice_max(support, n = 10, with_ties = FALSE) %>%
    ungroup() %>%
    mutate(
        corridorName = substr(corridorName, 1, 40),  # truncate untuk readability
        label = cluster_label
    ) %>%
    group_by(cluster) %>%
    mutate(rank = row_number()) %>%
    ungroup()

# Plot: Grouped comparison
p <- ggplot(top_items_per_cluster, 
            aes(x = reorder(corridorName, support), y = support, fill = factor(cluster))) +
    geom_col(alpha = 0.75, width = 0.7) +
    facet_wrap(~ label, scales = "free", nrow = 3, ncol = 2) +
    coord_flip() +
    scale_fill_brewer(palette = "Set2") +
    labs(
        title = "Top 10 Rute Paling Sering Per Cluster",
        subtitle = "Setiap cluster punya pola perjalanan berbeda — membuktikan per-cluster execution",
        x = "Corridor (Rute)",
        y = "Support (% dari transaksi cluster)"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "blue"),
        axis.text.y = element_text(size = 8),
        strip.text = element_text(face = "bold", size = 10),
        legend.position = "none"
    )

png("arm/visualisasi/plot_item_frequency_per_cluster.png", width = 1200, height = 900, res = 120)
print(p)
dev.off()

cat("    ✓ plot_item_frequency_per_cluster.png\n\n")

# Summary statistics
cat("    Item Frequency Summary Per Cluster:\n")
summary_items <- item_freq %>%
    group_by(cluster, cluster_label) %>%
    summarise(
        n_items = n(),
        max_support = max(support),
        top_corridor = corridorName[which.max(support)],
        mean_support = mean(support),
        .groups = "drop"
    )
print(summary_items)
cat("\n")
