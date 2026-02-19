# ===================================================================
# VISUALISASI GMM (Gaussian Mixture Model)
# ===================================================================
# Menghasilkan visualisasi lengkap dari analisis GMM Clustering
# BIC comparison, cluster scatters, PCA, heatmaps, boxplots
#
# Output: visualisasi/v_gmm/ (semua PNG)
# ===================================================================

library(readr)
library(dplyr)
library(ggplot2)
library(gridExtra)
library(tidyr)
library(scales)
library(mclust)
library(RColorBrewer)

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI GMM CLUSTERING\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")

OUT_DIR <- "visualisasi/v_gmm"

# Load data and models
gmm_model <- readRDS("gmm/gmm_model.rds")
pca_model <- readRDS("gmm/pca_model.rds")
gmm_data <- read_csv("gmm/gmm_dataset.csv", show_col_types = FALSE)
zscored <- read_csv("tj180_final.csv", show_col_types = FALSE)

k <- length(unique(gmm_data$cluster))
cat(sprintf("  Model: %s | G = %d clusters\n", gmm_model$modelName, k))
cat(sprintf("  BIC: %.1f\n", gmm_model$bic))
cat(sprintf("  Data: %d obs x %d features\n\n", nrow(zscored), ncol(zscored)))

# Custom color palette
if (k <= 12) {
    cluster_colors <- brewer.pal(max(k, 3), "Set3")
} else {
    cluster_colors <- colorRampPalette(brewer.pal(12, "Set3"))(k)
}

# ===================================================================
# 1. BIC Comparison Chart
# ===================================================================
cat("[1/8] BIC Comparison per Model & G\n")

# Use a smaller sample for BIC visualization (full data too slow)
set.seed(123)
sample_bic <- zscored[sample(nrow(zscored), min(10000, nrow(zscored))), ]
bic_res <- mclustBIC(sample_bic,
    G = 2:15,
    modelNames = c("EII", "VII", "EEI", "VVI")
)

bic_df <- as.data.frame(bic_res[, ])
bic_df$G <- as.integer(rownames(bic_df))
bic_long <- bic_df %>%
    pivot_longer(cols = -G, names_to = "Model", values_to = "BIC") %>%
    filter(!is.na(BIC))

p <- ggplot(bic_long, aes(x = G, y = BIC, color = Model, shape = Model)) +
    geom_line(linewidth = 1) +
    geom_point(size = 3) +
    scale_x_continuous(breaks = 2:15) +
    scale_color_manual(values = c("#E41A1C", "#377EB8", "#4DAF4A", "#984EA3")) +
    labs(
        title = "BIC Comparison: GMM Models",
        subtitle = sprintf(
            "Sample: %s obs | Higher BIC = Better fit | Best: VVI G=%d",
            format(nrow(sample_bic), big.mark = ","), k
        ),
        x = "Number of Components (G)",
        y = "BIC"
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        legend.position = "bottom"
    )
ggsave(file.path(OUT_DIR, "01_bic_comparison.png"), p,
    width = 10, height = 6, dpi = 150
)
cat("  Saved: 01_bic_comparison.png\n\n")

# ===================================================================
# 2. Cluster Size Distribution
# ===================================================================
cat("[2/8] Cluster Size Distribution\n")

cluster_sizes <- gmm_data %>%
    dplyr::count(cluster, name = "Count") %>%
    mutate(Pct = Count / sum(Count) * 100)

p <- ggplot(cluster_sizes, aes(
    x = factor(cluster), y = Count,
    fill = factor(cluster)
)) +
    geom_bar(stat = "identity", alpha = 0.85) +
    geom_text(
        aes(label = sprintf(
            "%s\n(%.1f%%)",
            format(Count, big.mark = ","), Pct
        )),
        vjust = -0.2, size = 3
    ) +
    scale_fill_manual(values = cluster_colors) +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.15))) +
    labs(
        title = sprintf("Cluster Size Distribution (G=%d)", k),
        subtitle = sprintf(
            "Model: %s | BIC: %.1f | Total: %s obs",
            gmm_model$modelName, gmm_model$bic,
            format(nrow(gmm_data), big.mark = ",")
        ),
        x = "Cluster", y = "Count"
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none"
    )
ggsave(file.path(OUT_DIR, "02_cluster_sizes.png"), p,
    width = 12, height = 6, dpi = 150
)
cat("  Saved: 02_cluster_sizes.png\n\n")

# ===================================================================
# 3. PCA 2D Scatter (by cluster)
# ===================================================================
cat("[3/8] PCA 2D Scatter by Cluster\n")

pca_scores <- predict(pca_model, zscored)
pca_df <- data.frame(
    PC1 = pca_scores[, 1],
    PC2 = pca_scores[, 2],
    Cluster = factor(gmm_data$cluster)
)

# Variance explained
ve <- summary(pca_model)$importance[2, 1:2] * 100

set.seed(42)
sample_idx <- sample(nrow(pca_df), min(30000, nrow(pca_df)))

p <- ggplot(pca_df[sample_idx, ], aes(x = PC1, y = PC2, color = Cluster)) +
    geom_point(alpha = 0.3, size = 0.6) +
    scale_color_manual(values = cluster_colors) +
    labs(
        title = sprintf("PCA 2D Projection (G=%d clusters)", k),
        subtitle = sprintf(
            "PC1: %.1f%% var | PC2: %.1f%% var | Sample: %s of %s",
            ve[1], ve[2],
            format(length(sample_idx), big.mark = ","),
            format(nrow(pca_df), big.mark = ",")
        ),
        x = sprintf("PC1 (%.1f%%)", ve[1]),
        y = sprintf("PC2 (%.1f%%)", ve[2])
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "right"
    ) +
    guides(color = guide_legend(override.aes = list(size = 3, alpha = 1)))
ggsave(file.path(OUT_DIR, "03_pca_scatter.png"), p,
    width = 12, height = 8, dpi = 150
)
cat("  Saved: 03_pca_scatter.png\n\n")

# ===================================================================
# 4. Pairwise Feature Scatter Plots
# ===================================================================
cat("[4/8] Pairwise Feature Scatter Plots\n")

scatter_df <- data.frame(
    tapIn = zscored$tapIn_hour,
    tapOut = zscored$tapOut_hour,
    duration = zscored$duration_minutes,
    Cluster = factor(gmm_data$cluster)
)

set.seed(42)
sdf <- scatter_df[sample(nrow(scatter_df), min(20000, nrow(scatter_df))), ]

p1 <- ggplot(sdf, aes(x = tapIn, y = tapOut, color = Cluster)) +
    geom_point(alpha = 0.3, size = 0.5) +
    scale_color_manual(values = cluster_colors) +
    labs(title = "tapIn vs tapOut", x = "tapIn_hour (Z)", y = "tapOut_hour (Z)") +
    theme_minimal(base_size = 10) +
    theme(legend.position = "none")

p2 <- ggplot(sdf, aes(x = tapIn, y = duration, color = Cluster)) +
    geom_point(alpha = 0.3, size = 0.5) +
    scale_color_manual(values = cluster_colors) +
    labs(title = "tapIn vs Duration", x = "tapIn_hour (Z)", y = "duration (Z)") +
    theme_minimal(base_size = 10) +
    theme(legend.position = "none")

p3 <- ggplot(sdf, aes(x = tapOut, y = duration, color = Cluster)) +
    geom_point(alpha = 0.3, size = 0.5) +
    scale_color_manual(values = cluster_colors) +
    labs(title = "tapOut vs Duration", x = "tapOut_hour (Z)", y = "duration (Z)") +
    theme_minimal(base_size = 10) +
    theme(legend.position = "none")

# Legend plot
legend_plot <- ggplot(sdf, aes(x = tapIn, y = tapOut, color = Cluster)) +
    geom_point(size = 2) +
    scale_color_manual(values = cluster_colors) +
    guides(color = guide_legend(ncol = 5, override.aes = list(size = 4, alpha = 1))) +
    theme_void() +
    theme(legend.position = "bottom", legend.text = element_text(size = 9))
# Combine without cowplot
combined <- arrangeGrob(p1, p2, p3, ncol = 3, top = "Pairwise Feature Scatter by Cluster")
ggsave(file.path(OUT_DIR, "04_pairwise_scatter.png"), combined,
    width = 18, height = 6, dpi = 150
)
cat("  Saved: 04_pairwise_scatter.png\n\n")

# ===================================================================
# 5. Cluster Centers Heatmap
# ===================================================================
cat("[5/8] Cluster Centers Heatmap\n")

# Compute cluster means per feature (Z-scored)
cluster_means <- scatter_df %>%
    group_by(Cluster) %>%
    summarise(
        tapIn_hour = mean(tapIn),
        tapOut_hour = mean(tapOut),
        duration_minutes = mean(duration),
        .groups = "drop"
    )

means_long <- cluster_means %>%
    pivot_longer(cols = -Cluster, names_to = "Feature", values_to = "Mean_Z")

p <- ggplot(means_long, aes(x = Feature, y = Cluster, fill = Mean_Z)) +
    geom_tile(color = "white", linewidth = 0.5) +
    geom_text(aes(label = sprintf("%.2f", Mean_Z)), size = 3.5) +
    scale_fill_gradient2(
        low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
        midpoint = 0, name = "Mean Z-score"
    ) +
    labs(
        title = "Cluster Centers Heatmap (Z-scored)",
        subtitle = sprintf("G=%d clusters | %d features", k, ncol(zscored)),
        x = "Feature", y = "Cluster"
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold"),
        axis.text.x = element_text(angle = 0, hjust = 0.5)
    )
ggsave(file.path(OUT_DIR, "05_cluster_centers_heatmap.png"), p,
    width = 9, height = 8, dpi = 150
)
cat("  Saved: 05_cluster_centers_heatmap.png\n\n")

# ===================================================================
# 6. Per-Cluster Feature Boxplots
# ===================================================================
cat("[6/8] Per-Cluster Feature Boxplots\n")

box_long <- scatter_df %>%
    pivot_longer(
        cols = c(tapIn, tapOut, duration),
        names_to = "Feature", values_to = "Value"
    )

p <- ggplot(box_long, aes(x = Cluster, y = Value, fill = Cluster)) +
    geom_boxplot(outlier.size = 0.3, outlier.alpha = 0.3, alpha = 0.7) +
    scale_fill_manual(values = cluster_colors) +
    facet_wrap(~Feature, scales = "free_y", ncol = 1) +
    labs(
        title = "Feature Distributions per Cluster (Z-scored)",
        x = "Cluster", y = "Z-score"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none",
        strip.text = element_text(face = "bold", size = 12)
    )
ggsave(file.path(OUT_DIR, "06_cluster_boxplots.png"), p,
    width = 14, height = 12, dpi = 150
)
cat("  Saved: 06_cluster_boxplots.png\n\n")

# ===================================================================
# 7. Cluster Means in Original Scale (Reverse Z)
# ===================================================================
cat("[7/8] Cluster Means in Original Scale\n")

# Get scaling params if available
if (file.exists("data_preparation/artifacts/scaling_params.rds")) {
    sp <- readRDS("data_preparation/artifacts/scaling_params.rds")
    cat("  Loaded scaling_params.rds\n")
} else {
    # Compute from step6
    s6 <- read_csv("data_preparation/csv_outputs/step6.csv", show_col_types = FALSE)
    sp <- list(
        tapIn_hour = list(mean = mean(s6$tapIn_hour), sd = sd(s6$tapIn_hour)),
        tapOut_hour = list(mean = mean(s6$tapOut_hour), sd = sd(s6$tapOut_hour)),
        duration_minutes = list(mean = mean(s6$duration_minutes), sd = sd(s6$duration_minutes))
    )
}

# Reverse Z-score
cluster_orig <- cluster_means %>%
    mutate(
        tapIn_real = tapIn_hour * sp$tapIn_hour$sd + sp$tapIn_hour$mean,
        tapOut_real = tapOut_hour * sp$tapOut_hour$sd + sp$tapOut_hour$mean,
        duration_real = duration_minutes * sp$duration_minutes$sd + sp$duration_minutes$mean
    )

cat("  Cluster Centers (Original Scale):\n")
print(cluster_orig %>% select(Cluster, tapIn_real, tapOut_real, duration_real))

orig_long <- cluster_orig %>%
    select(Cluster, tapIn_real, tapOut_real, duration_real) %>%
    pivot_longer(-Cluster, names_to = "Feature", values_to = "Value")
orig_long$Feature <- factor(orig_long$Feature,
    labels = c("Duration (min)", "tapIn (jam)", "tapOut (jam)")
)

p <- ggplot(orig_long, aes(x = Cluster, y = Value, fill = Cluster)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    scale_fill_manual(values = cluster_colors) +
    facet_wrap(~Feature, scales = "free_y", ncol = 1) +
    labs(
        title = "Cluster Centers (Skala Asli / Original Scale)",
        subtitle = "De-normalized from Z-score",
        x = "Cluster", y = ""
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none",
        strip.text = element_text(face = "bold", size = 12)
    )
ggsave(file.path(OUT_DIR, "07_cluster_means_original.png"), p,
    width = 14, height = 10, dpi = 150
)
cat("  Saved: 07_cluster_means_original.png\n\n")

# ===================================================================
# 8. Uncertainty Plot
# ===================================================================
cat("[8/8] Classification Uncertainty\n")

uncertainty <- gmm_model$uncertainty
unc_df <- data.frame(
    Cluster = factor(gmm_data$cluster),
    Uncertainty = uncertainty
)

p1 <- ggplot(unc_df, aes(x = Uncertainty)) +
    geom_histogram(bins = 60, fill = "#984EA3", alpha = 0.7) +
    labs(
        title = "Classification Uncertainty Distribution",
        subtitle = sprintf(
            "Mean = %.4f | Median = %.4f | Max = %.4f",
            mean(uncertainty), median(uncertainty), max(uncertainty)
        ),
        x = "Uncertainty", y = "Frequency"
    ) +
    theme_minimal(base_size = 12) +
    theme(plot.title = element_text(face = "bold"))

p2 <- ggplot(unc_df, aes(x = Cluster, y = Uncertainty, fill = Cluster)) +
    geom_boxplot(outlier.size = 0.3, alpha = 0.7) +
    scale_fill_manual(values = cluster_colors) +
    labs(
        title = "Uncertainty per Cluster",
        x = "Cluster", y = "Uncertainty"
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none"
    )

combined <- arrangeGrob(p1, p2, ncol = 2)
ggsave(file.path(OUT_DIR, "08_uncertainty.png"), combined,
    width = 14, height = 6, dpi = 150
)
cat("  Saved: 08_uncertainty.png\n")

# Summary
cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI GMM SELESAI\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat(sprintf("  Output directory: %s/\n", OUT_DIR))
cat(sprintf("  Total files: %d\n\n", length(list.files(OUT_DIR))))
