# ===================================================================
# ARM VISUALISASI — 01 Rules Per Cluster Comparison
# ===================================================================
# Menampilkan perbandingan metrics (jumlah rules, lift, confidence)
# across semua cluster — MEMBUKTIKAN per-cluster execution
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)
library(tidyr)
library(scales)

cat("\n[VIZ] 01 Rules Per Cluster Comparison\n")

# Load data
rules_all <- read_csv("arm/hasil/rules_by_lift_all.csv", show_col_types = FALSE)
k_opt <- as.integer(trimws(readLines("gmm/hasil/optimal_k.txt")[1]))

# Ringkasan per cluster
summary_stats <- rules_all %>%
    group_by(cluster) %>%
    summarise(
        n_rules      = n(),
        med_support  = median(support),
        med_conf     = median(confidence),
        med_lift     = median(lift),
        max_lift     = max(lift),
        min_support  = min(support),
        mean_lift    = mean(lift),
        .groups = "drop"
    ) %>%
    mutate(cluster = factor(cluster))

# Baca cluster labels
profile <- read_csv("gmm/hasil/cluster_profiles.csv", show_col_types = FALSE)
label_map <- profile %>% select(cluster, label)

summary_stats <- summary_stats %>%
    left_join(label_map, by = "cluster")

# --- [1] Plot: Jumlah rules per cluster (bar chart) ---
p1 <- ggplot(summary_stats, aes(x = reorder(cluster, -n_rules), y = n_rules, fill = cluster)) +
    geom_col(alpha = 0.75, width = 0.6) +
    geom_text(aes(label = n_rules), vjust = -0.5, size = 3.5, fontface = "bold") +
    scale_fill_brewer(palette = "Set2") +
    labs(
        title = "Jumlah Association Rules Per Cluster",
        subtitle = "ARM dijalankan TERPISAH per cluster GMM",
        x = "Cluster",
        y = "Banyak Rules",
        fill = "Cluster"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "blue"),
        axis.text.x = element_text(angle = 45, hjust = 1)
    )

# --- [2] Plot: Lift statistics (box-like comparison) ---
p2 <- ggplot(summary_stats %>% filter(n_rules > 0), 
             aes(x = cluster, y = max_lift, fill = cluster)) +
    geom_col(alpha = 0.7, width = 0.5) +
    geom_point(aes(y = med_lift), size = 3, shape = 21, fill = "white", stroke = 1.5) +
    geom_text(aes(y = max_lift, label = sprintf("%.0f", max_lift)), vjust = -0.3, size = 3) +
    scale_fill_brewer(palette = "Set2") +
    scale_y_log10() +
    labs(
        title = "Lift Range Per Cluster (Max dan Median)",
        subtitle = "Cluster 5 punya lift tertinggi (240+) — pengguna intensif punya pola kuat",
        x = "Cluster",
        y = "Lift (log scale)",
        fill = "Cluster"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 10, color = "darkred"),
        legend.position = "none"
    )

# --- [3] Plot: Confidence statistics ---
p3 <- ggplot(summary_stats %>% filter(n_rules > 0),
             aes(x = factor(cluster), y = med_conf, fill = cluster)) +
    geom_col(alpha = 0.7, width = 0.6) +
    geom_text(aes(label = sprintf("%.2f", med_conf)), vjust = -0.3, size = 3) +
    scale_fill_brewer(palette = "Set2") +
    scale_y_continuous(limits = c(0, 1)) +
    labs(
        title = "Median Confidence Per Cluster",
        subtitle = "Cluster 3 paling tinggi (0.78) — pola pagi sangat konsisten",
        x = "Cluster",
        y = "Median Confidence",
        fill = "Cluster"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 10),
        legend.position = "none"
    )

# --- [4] Table visualization (cluster summary) ---
summary_display <- summary_stats %>%
    filter(n_rules > 0) %>%
    select(cluster, label, n_rules, med_support, med_conf, med_lift, max_lift) %>%
    mutate(
        med_support = sprintf("%.5f", med_support),
        med_conf    = sprintf("%.2f", med_conf),
        med_lift    = sprintf("%.1f", med_lift),
        max_lift    = sprintf("%.0f", max_lift)
    )

p4 <- tableGrob(summary_display, rows = NULL, theme = ttheme_default(
    base_size = 9,
    padding = unit(c(2, 2), "mm")
))

# Combine all plots
library(patchwork)

combined <- (p1 + p2) / (p3 + p4) +
    plot_layout(heights = c(1, 1.2))

png("arm/visualisasi/plot_cluster_comparison.png", width = 1200, height = 900, res = 120)
print(combined)
dev.off()

cat("    ✓ plot_cluster_comparison.png\n\n")
