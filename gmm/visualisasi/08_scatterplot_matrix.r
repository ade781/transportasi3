# ===================================================================
# GMM VISUALISASI — 08 PCA Projection & Feature Relationships
# ===================================================================
# Menampilkan 4D feature space dalam 2D via PCA untuk visualisasi
# bagaimana cluster terpisah dalam ruang multidimensi
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)
library(tidyr)

cat("\n[VIZ] 08 PCA Projection of 4 Continuous Features\n")

# Load
data_labeled <- read_csv("gmm/hasil/cluster_labeled.csv", show_col_types = FALSE)

# Select 4 continuous z-score features
features_z <- data_labeled %>%
    select(
        cluster, label,
        z_tapIn_hour,
        z_duration_minutes,
        z_n_trips,
        z_n_days_month
    ) %>%
    na.omit()

# PCA
features_matrix <- features_z %>%
    select(z_tapIn_hour, z_duration_minutes, z_n_trips, z_n_days_month) %>%
    as.matrix()

pca_result <- prcomp(features_matrix, scale = TRUE)
pca_data <- as.data.frame(pca_result$x[, 1:2])
pca_data$cluster <- features_z$cluster
pca_data$label <- features_z$label

# Variance explained
var_explained <- round(100 * pca_result$sdev[1:2]^2 / sum(pca_result$sdev^2), 1)

# Plot 1: PC1 × PC2 (main variance)
p1 <- ggplot(pca_data %>% sample_n(min(15000, nrow(pca_data))),
             aes(x = PC1, y = PC2, color = factor(cluster), alpha = 0.3)) +
    geom_point(size = 1.5, shape = 16) +
    geom_density2d(aes(alpha = NA), color = "gray50", size = 0.3) +
    scale_color_brewer(palette = "Set2", name = "Cluster") +
    scale_alpha(range = c(0.1, 0.5), guide = "none") +
    labs(
        title = "PCA: First 2 Principal Components (4D → 2D)",
        subtitle = sprintf("PC1 explains %.1f%% | PC2 explains %.1f%%", var_explained[1], var_explained[2]),
        x = sprintf("PC1 (%.1f%% variance)", var_explained[1]),
        y = sprintf("PC2 (%.1f%% variance)", var_explained[2]),
        caption = "Scatter with density contours menunjukkan cluster separation"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 13),
        plot.subtitle = element_text(size = 10, color = "blue")
    )

png("gmm/visualisasi/plot_pca_biplot.png", width = 900, height = 700, res = 120)
print(p1)
dev.off()

cat("    ✓ plot_pca_biplot.png\n")

# Plot 2: Feature loadings (importance per component)
loadings_df <- as.data.frame(pca_result$rotation[, 1:2])
loadings_df$Feature <- rownames(loadings_df)
loadings_df <- loadings_df %>%
    mutate(
        Feature = case_when(
            Feature == "z_tapIn_hour" ~ "Waktu Tap-in",
            Feature == "z_duration_minutes" ~ "Durasi Perjalanan",
            Feature == "z_n_trips" ~ "Trips/Hari",
            Feature == "z_n_days_month" ~ "Hari/Bulan",
            TRUE ~ Feature
        )
    ) %>%
    pivot_longer(cols = c(PC1, PC2), names_to = "PC", values_to = "Loading")

p2 <- ggplot(loadings_df, aes(x = Feature, y = Loading, fill = PC)) +
    geom_col(position = "dodge", alpha = 0.8, width = 0.6) +
    geom_hline(yintercept = 0, color = "black", size = 0.3) +
    scale_fill_brewer(palette = "Set1", name = "Principal Component") +
    labs(
        title = "Feature Contributions to PCA",
        subtitle = "Loadings show which features drive cluster separation",
        x = "Feature",
        y = "Loading (Contribution)"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 13),
        plot.subtitle = element_text(size = 10),
        axis.text.x = element_text(angle = 45, hjust = 1)
    )

png("gmm/visualisasi/plot_pca_loadings.png", width = 800, height = 600, res = 120)
print(p2)
dev.off()

cat("    ✓ plot_pca_loadings.png\n\n")

# Print PCA summary
cat("    PCA Summary:\n")
cat(sprintf("    PC1 variance explained: %.2f%%\n", var_explained[1]))
cat(sprintf("    PC2 variance explained: %.2f%%\n", var_explained[2]))
cat(sprintf("    Cumulative: %.2f%%\n\n", sum(var_explained)))

cat("    Feature Loadings (importance):\n")
print(round(pca_result$rotation[, 1:2], 3))
cat("\n")
