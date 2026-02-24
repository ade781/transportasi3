# ===================================================================
# ARM VISUALISASI — 04 Rule Length Distribution Per Cluster
# ===================================================================
# Bar chart menunjukkan distribusi (2-item rules vs 3-item rules)
# per cluster — menunjukkan karakteristik berbeda setiap cluster
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)
library(tidyr)

cat("\n[VIZ] 04 Rule Length Distribution Per Cluster\n")

# Load
rules_all <- read_csv("arm/hasil/rules_by_lift_all.csv", show_col_types = FALSE)
profile   <- read_csv("gmm/hasil/cluster_profiles.csv", show_col_types = FALSE)

# Join labels
rules_labeled <- rules_all %>%
    left_join(profile %>% select(cluster, label), by = "cluster")

# Count 2-item vs 3-item rules
rule_length_dist <- rules_labeled %>%
    filter(!is.na(n_2item)) %>%  # gunakan kolom existing atau count dari yang ada
    distinct(cluster, label, .keep_all = TRUE) %>%
    select(cluster, label)

# Lebih baik: hitung dari rules langsung
rule_length_dist <- rules_labeled %>%
    mutate(
        rule_len = ifelse(grepl(",", rules), 3, 2)  # rough count berdasarkan comma dalam rule string
    ) %>%
    group_by(cluster, label, rule_len) %>%
    summarise(n_rules = n(), .groups = "drop") %>%
    mutate(
        rule_len = sprintf("%d-item", rule_len),
        label = factor(label)
    )

# Plot 1: Stacked bar chart
p1 <- ggplot(rule_length_dist, aes(x = label, y = n_rules, fill = rule_len)) +
    geom_col(alpha = 0.8, position = "dodge") +
    geom_text(aes(label = n_rules), position = position_dodge(width = 0.9), vjust = -0.3, size = 3) +
    scale_fill_brewer(palette = "Pastel1", name = "Rule Length") +
    labs(
        title = "Distribusi Panjang Rules Per Cluster",
        subtitle = "Cluster 5 (Penumpang Intensif) dominan dengan 3-item rules",
        x = "Cluster",
        y = "Banyak Rules",
        fill = "Rule Type"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "darkred"),
        axis.text.x = element_text(angle = 45, hjust = 1),
        legend.position = "right"
    )

png("arm/visualisasi/plot_rule_length_distribution.png", width = 900, height = 600, res = 120)
print(p1)
dev.off()

cat("    ✓ plot_rule_length_distribution.png\n\n")

# Plot 2: Bubble chart — Cluster characteristics
cluster_chars <- rules_labeled %>%
    group_by(cluster, label) %>%
    summarise(
        n_rules     = n(),
        med_lift    = median(lift),
        med_conf    = median(confidence),
        mean_support = mean(support),
        .groups = "drop"
    ) %>%
    filter(n_rules > 0)

p2 <- ggplot(cluster_chars, aes(x = med_conf, y = med_lift, size = n_rules, 
                                color = label, label = label)) +
    geom_point(alpha = 0.6) +
    geom_text(vjust = -1.2, size = 3, fontface = "bold") +
    scale_size_continuous(name = "# Rules", range = c(3, 12)) +
    scale_color_brewer(palette = "Set2", name = "Cluster") +
    scale_y_log10() +
    labs(
        title = "Cluster Characteristics: Confidence × Lift × Rule Count",
        subtitle = "Bubble size = jumlah rules | Cluster 5 jelas dominan",
        x = "Median Confidence",
        y = "Median Lift (log)",
        caption = "Semakin jauh kanan-atas = semakin baik kualitas rules"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "blue"),
        legend.position = "right"
    )

png("arm/visualisasi/plot_cluster_bubble_characteristics.png", width = 900, height = 650, res = 120)
print(p2)
dev.off()

cat("    ✓ plot_cluster_bubble_characteristics.png\n\n")
