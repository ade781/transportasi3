# ===================================================================
# VISUALISASI ARM (Association Rule Mining)
# ===================================================================
# Menghasilkan visualisasi lengkap dari analisis ARM - FP Growth
# Item frequency, rule scatter, top rules, heatmaps
#
# Output: visualisasi/v_arm/ (semua PNG)
# ===================================================================

library(readr)
library(dplyr)
library(ggplot2)
library(gridExtra)
library(tidyr)
library(scales)
library(arules)

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI ARM (ASSOCIATION RULE MINING)\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")

OUT_DIR <- "visualisasi/v_arm"

# Load data
arm_data <- read_csv("arm/arm_dataset.csv", show_col_types = FALSE)
arm_rules <- readRDS("arm/arm_rules.rds")
arm_trans <- readRDS("arm/arm_transactions.rds")

n_rules <- length(arm_rules)
n_items <- ncol(arm_trans)
n_trans <- nrow(arm_trans)

cat(sprintf(
    "  Transactions: %s | Items: %d | Rules: %d\n\n",
    format(n_trans, big.mark = ","), n_items, n_rules
))

# ===================================================================
# 1. Dataset Overview - Discretized Features
# ===================================================================
cat("[1/8] Dataset Overview\n")

cat("  Head arm_dataset.csv:\n")
print(head(arm_data, 5))
write_csv(head(arm_data, 10), file.path(OUT_DIR, "01_arm_dataset_head.csv"))
cat("  Saved: 01_arm_dataset_head.csv\n\n")

# ===================================================================
# 2. Distribusi Fitur Diskrit
# ===================================================================
cat("[2/8] Distribusi Fitur Diskrit\n")

# Waktu Berangkat
p1 <- ggplot(arm_data, aes(x = waktu_berangkat, fill = waktu_berangkat)) +
    geom_bar(alpha = 0.8) +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.3, size = 3) +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
    labs(title = "Waktu Berangkat", x = "", y = "Count") +
    theme_minimal(base_size = 10) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none",
        axis.text.x = element_text(angle = 30, hjust = 1)
    )

# Waktu Tiba
p2 <- ggplot(arm_data, aes(x = waktu_tiba, fill = waktu_tiba)) +
    geom_bar(alpha = 0.8) +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.3, size = 3) +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
    labs(title = "Waktu Tiba", x = "", y = "Count") +
    theme_minimal(base_size = 10) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none",
        axis.text.x = element_text(angle = 30, hjust = 1)
    )

# Durasi
p3 <- ggplot(arm_data, aes(x = kategori_durasi, fill = kategori_durasi)) +
    geom_bar(alpha = 0.8) +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.3, size = 3) +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
    labs(title = "Kategori Durasi", x = "", y = "Count") +
    theme_minimal(base_size = 10) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none",
        axis.text.x = element_text(angle = 30, hjust = 1)
    )

# Tipe Hari
p4 <- ggplot(arm_data, aes(x = tipe_hari, fill = tipe_hari)) +
    geom_bar(alpha = 0.8) +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.3, size = 3) +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
    labs(title = "Tipe Hari", x = "", y = "Count") +
    theme_minimal(base_size = 10) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none"
    )

combined <- arrangeGrob(p1, p2, p3, p4,
    ncol = 2,
    top = "Distribusi Fitur Diskrit (ARM Input)"
)
ggsave(file.path(OUT_DIR, "02_discrete_distributions.png"), combined,
    width = 14, height = 10, dpi = 150
)
cat("  Saved: 02_discrete_distributions.png\n\n")

# ===================================================================
# 3. Cluster Distribution per Discretized Feature
# ===================================================================
cat("[3/8] Cluster Distribution per Feature\n")

# GMM Cluster distribution
cluster_dist <- arm_data %>%
    count(segmen_gmm, sort = TRUE)
cluster_dist$segmen_gmm <- factor(cluster_dist$segmen_gmm,
    levels = cluster_dist$segmen_gmm
)

p <- ggplot(cluster_dist, aes(x = segmen_gmm, y = n, fill = segmen_gmm)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    geom_text(aes(label = format(n, big.mark = ",")), vjust = -0.3, size = 3) +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
    labs(
        title = "GMM Segment Distribution in ARM Dataset",
        x = "Segment (Cluster)", y = "Count"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none",
        axis.text.x = element_text(angle = 45, hjust = 1)
    )
ggsave(file.path(OUT_DIR, "03_cluster_distribution.png"), p,
    width = 12, height = 6, dpi = 150
)
cat("  Saved: 03_cluster_distribution.png\n\n")

# ===================================================================
# 4. Item Frequency (from transactions)
# ===================================================================
cat("[4/8] Item Frequency\n")

item_freq <- itemFrequency(arm_trans, type = "relative")
freq_df <- data.frame(
    Item = names(item_freq),
    Frequency = as.numeric(item_freq),
    stringsAsFactors = FALSE
) %>%
    arrange(desc(Frequency))
freq_df$Item <- factor(freq_df$Item, levels = rev(freq_df$Item))

p <- ggplot(freq_df, aes(x = Item, y = Frequency, fill = Frequency)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    coord_flip() +
    scale_fill_gradient(low = "#FEE08B", high = "#D73027") +
    labs(
        title = "Item Frequency (Relative Support)",
        subtitle = sprintf(
            "%d items across %s transactions",
            n_items, format(n_trans, big.mark = ",")
        ),
        x = "", y = "Relative Frequency (Support)"
    ) +
    theme_minimal(base_size = 10) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none"
    )
ggsave(file.path(OUT_DIR, "04_item_frequency.png"), p,
    width = 10, height = max(8, n_items * 0.35), dpi = 150
)
cat("  Saved: 04_item_frequency.png\n\n")

# ===================================================================
# 5. Support vs Confidence Scatter (colored by Lift)
# ===================================================================
cat("[5/8] Support vs Confidence Scatter\n")

rules_df <- data.frame(
    support = quality(arm_rules)$support,
    confidence = quality(arm_rules)$confidence,
    lift = quality(arm_rules)$lift,
    lhs = labels(lhs(arm_rules)),
    rhs = labels(rhs(arm_rules)),
    stringsAsFactors = FALSE
)

p <- ggplot(rules_df, aes(x = support, y = confidence, color = lift, size = lift)) +
    geom_point(alpha = 0.6) +
    scale_color_gradient2(
        low = "#2166AC", mid = "#FFFFBF", high = "#B2182B",
        midpoint = median(rules_df$lift),
        name = "Lift"
    ) +
    scale_size_continuous(range = c(1, 5), guide = "none") +
    labs(
        title = "Association Rules: Support vs Confidence",
        subtitle = sprintf(
            "%d rules | Lift range: %.2f - %.2f",
            nrow(rules_df),
            min(rules_df$lift), max(rules_df$lift)
        ),
        x = "Support", y = "Confidence"
    ) +
    theme_minimal(base_size = 12) +
    theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_DIR, "05_support_confidence_scatter.png"), p,
    width = 10, height = 7, dpi = 150
)
cat("  Saved: 05_support_confidence_scatter.png\n\n")

# ===================================================================
# 6. Top 20 Rules by Lift
# ===================================================================
cat("[6/8] Top 20 Rules by Lift\n")

top_rules <- rules_df %>%
    arrange(desc(lift)) %>%
    head(20) %>%
    mutate(Rule = paste0(lhs, " => ", rhs))
top_rules$Rule <- factor(top_rules$Rule, levels = rev(top_rules$Rule))

p <- ggplot(top_rules, aes(x = Rule, y = lift, fill = confidence)) +
    geom_bar(stat = "identity", alpha = 0.85) +
    coord_flip() +
    scale_fill_gradient(low = "#FEE08B", high = "#D73027", name = "Confidence") +
    labs(
        title = "Top 20 Association Rules by Lift",
        subtitle = sprintf(
            "Min confidence: %.2f | Min support: %.4f",
            min(top_rules$confidence), min(top_rules$support)
        ),
        x = "", y = "Lift"
    ) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_DIR, "06_top20_rules_lift.png"), p,
    width = 14, height = 8, dpi = 150
)
cat("  Saved: 06_top20_rules_lift.png\n\n")

# ===================================================================
# 7. Rules Length Distribution
# ===================================================================
cat("[7/8] Rules Length Distribution\n")

rules_df$length <- size(arm_rules)

p <- ggplot(rules_df, aes(x = factor(length))) +
    geom_bar(fill = "#377EB8", alpha = 0.8) +
    geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.3) +
    labs(
        title = "Rules by Length (Number of Items)",
        subtitle = sprintf("Total: %d rules", nrow(rules_df)),
        x = "Rule Length", y = "Count"
    ) +
    theme_minimal(base_size = 12) +
    theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_DIR, "07_rules_length_dist.png"), p,
    width = 8, height = 5, dpi = 150
)
cat("  Saved: 07_rules_length_dist.png\n\n")

# ===================================================================
# 8. Cluster-Feature Heatmap
# ===================================================================
cat("[8/8] Cluster x Waktu Berangkat Heatmap\n")

# Cross-tabulation: cluster x waktu_berangkat
cross_tab <- arm_data %>%
    count(segmen_gmm, waktu_berangkat) %>%
    group_by(segmen_gmm) %>%
    mutate(pct = n / sum(n) * 100)

p <- ggplot(cross_tab, aes(x = waktu_berangkat, y = segmen_gmm, fill = pct)) +
    geom_tile(color = "white", linewidth = 0.5) +
    geom_text(aes(label = sprintf("%.0f%%", pct)), size = 3) +
    scale_fill_gradient(low = "#F7F7F7", high = "#D73027", name = "% dalam cluster") +
    labs(
        title = "Heatmap: GMM Cluster x Waktu Berangkat",
        subtitle = "Proporsi waktu keberangkatan di setiap cluster",
        x = "Waktu Berangkat", y = "Segmen GMM (Cluster)"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(face = "bold"),
        axis.text.x = element_text(angle = 30, hjust = 1)
    )
ggsave(file.path(OUT_DIR, "08_cluster_waktu_heatmap.png"), p,
    width = 12, height = 8, dpi = 150
)
cat("  Saved: 08_cluster_waktu_heatmap.png\n")

# Durasi x Cluster heatmap
cross_dur <- arm_data %>%
    count(segmen_gmm, kategori_durasi) %>%
    group_by(segmen_gmm) %>%
    mutate(pct = n / sum(n) * 100)

p <- ggplot(cross_dur, aes(x = kategori_durasi, y = segmen_gmm, fill = pct)) +
    geom_tile(color = "white", linewidth = 0.5) +
    geom_text(aes(label = sprintf("%.0f%%", pct)), size = 3) +
    scale_fill_gradient(low = "#F7F7F7", high = "#2166AC", name = "% dalam cluster") +
    labs(
        title = "Heatmap: GMM Cluster x Kategori Durasi",
        subtitle = "Proporsi kategori durasi di setiap cluster",
        x = "Kategori Durasi", y = "Segmen GMM (Cluster)"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(face = "bold"),
        axis.text.x = element_text(angle = 30, hjust = 1)
    )
ggsave(file.path(OUT_DIR, "08_cluster_durasi_heatmap.png"), p,
    width = 12, height = 8, dpi = 150
)
cat("  Saved: 08_cluster_durasi_heatmap.png\n")

# Summary
cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI ARM SELESAI\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat(sprintf("  Output directory: %s/\n", OUT_DIR))
cat(sprintf("  Total files: %d\n\n", length(list.files(OUT_DIR))))
