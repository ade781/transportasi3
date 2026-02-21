# ===================================================================
# GMM ANALYSIS '€” Gaussian Mixture Model untuk Pola Perjalanan
# ===================================================================
# Target  : Segmentasi 162,719 perjalanan TransJakarta
# Fitur   : 3 temporal (tapIn_hour, tapOut_hour, duration_minutes)
# Method  : mclustBIC() + Mclust() '€” diagonal covariance models
# Models  : EII, VII, EEI, VVI (diagonal '€” safe from SVD errors)
#
# Input   : tj180_final.csv (root level)
#           Format: 162,719 rows x 3 cols (Z-scored)
#
# Output  :
#   gmm_model.rds              -- Fitted mclust model object
#   pca_model.rds              -- PCA model for visualization
#   gmm_dataset.csv            -- Data + posterior probs + cluster
#   gmm_posterior.csv           -- Full posterior probability matrix
#   gmm_clusters.txt           -- Cluster summary statistics
#   gmm_visualization.pdf      -- Scatter plots + BIC curve + bar chart
#
# CATATAN (Soft Clustering):
#   GMM adalah SOFT clustering -- setiap observasi memiliki
#   probabilitas posterior untuk SETIAP cluster, bukan hanya
#   satu cluster assignment. File gmm_dataset.csv menyimpan
#   semua probabilitas posterior + hard assignment (argmax).
# ===================================================================

library(readr)
library(mclust)
library(ggplot2)
library(dplyr)
library(gridExtra)

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("GMM ANALYSIS '€” SEGMENTASI POLA PERJALANAN TRANSJAKARTA\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")

# ===================================================================
# 1. Load & Verify Data
# ===================================================================
cat("[1/8] LOADING DATA\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

data <- read_csv("tj180_final.csv", show_col_types = FALSE)
features_mat <- as.matrix(data)

cat(sprintf("  Dimensions : %d rows x %d cols\n", nrow(data), ncol(data)))
cat(sprintf("  Features   : %s\n", paste(names(data), collapse = ", ")))
cat(sprintf("  NA values  : %d\n\n", sum(is.na(features_mat))))

# Verify Z-score (mean ~ 0, sd ~ 1)
cat("  Z-score verification:\n")
for (col in names(data)) {
  m <- mean(data[[col]], na.rm = TRUE)
  s <- sd(data[[col]], na.rm = TRUE)
  cat(sprintf(
    "    %-20s: mean = %+.6f, sd = %.6f %s\n",
    col, m, s,
    ifelse(abs(m) < 0.01 & abs(s - 1) < 0.01, "[OK]", "[WARNING]")
  ))
}
cat("\n")

# ===================================================================
# 2. BIC Computation '€” mclustBIC()
# ===================================================================
cat("[2/8] COMPUTING BIC (mclustBIC)\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

# Only diagonal models '€” non-diagonal (VEE, EVE, VVE, EEE) cause SVD errors
safe_models <- c("EII", "VII", "EEI", "VVI")
G_range <- 2:15

cat(sprintf("  G range    : %d to %d\n", min(G_range), max(G_range)))
cat(sprintf("  Model types: %s\n", paste(safe_models, collapse = ", ")))
cat("  Computing BIC matrix...\n\n")

bic_res <- mclustBIC(features_mat,
  G          = G_range,
  modelNames = safe_models,
  verbose    = FALSE
)

cat("  BIC Matrix:\n")
print(bic_res)
cat("\n")

# ===================================================================
# 3. BIC Ranking & Model Selection
# ===================================================================
cat("[3/8] MODEL SELECTION\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

# Top 10 models by BIC (mclust convention: higher BIC = better)
top10 <- pickBIC(bic_res, 10)
cat("  Top 10 models (higher BIC = better):\n")
for (i in seq_along(top10)) {
  cat(sprintf("    %2d. %-10s : BIC = %12.1f\n", i, names(top10)[i], top10[i]))
}

# Best model info
best_name <- names(top10)[1]
best_bic <- top10[1]
parts <- strsplit(best_name, ",")[[1]]
best_modelName <- parts[1]
best_G <- as.integer(parts[2])

cat(sprintf(
  "\n  >>> BEST MODEL: %s with G=%d (BIC = %.1f)\n\n",
  best_modelName, best_G, best_bic
))

# ===================================================================
# 4. Fit Best Model '€” Mclust()
# ===================================================================
cat("[4/8] FITTING BEST MODEL\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

cat(sprintf("  Fitting %s, G=%d ...\n", best_modelName, best_G))
gmm_fit <- Mclust(features_mat, x = bic_res)

if (is.null(gmm_fit)) {
  cat("  ERROR: Mclust() returned NULL. Trying explicit parameters...\n")
  gmm_fit <- Mclust(features_mat,
    G          = best_G,
    modelNames = best_modelName,
    verbose    = FALSE
  )
}

if (is.null(gmm_fit)) {
  stop("GMM fitting failed completely!")
}

cat(sprintf("  Model Name     : %s\n", gmm_fit$modelName))
cat(sprintf("  Clusters (G)   : %d\n", gmm_fit$G))
cat(sprintf("  Log-likelihood : %.2f\n", gmm_fit$loglik))
cat(sprintf("  Num parameters : %d\n", gmm_fit$df))
cat(sprintf("  BIC            : %.2f\n\n", summary(gmm_fit)$bic))

# ===================================================================
# 5. Cluster Summary
# ===================================================================
cat("[5/8] CLUSTER SUMMARY\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

optimal_G <- gmm_fit$G

# Cluster sizes
cat("\n  Cluster Sizes:\n")
cluster_sizes <- table(gmm_fit$classification)
for (k in seq_len(optimal_G)) {
  n <- cluster_sizes[as.character(k)]
  pct <- (n / nrow(features_mat)) * 100
  bar <- paste0(rep("|", max(1, round(pct / 2))), collapse = "")
  cat(sprintf("    Cluster %2d: %7d records (%5.1f%%) %s\n", k, n, pct, bar))
}

# Cluster centers
cat("\n  Cluster Centers (Z-scored):\n")
centers <- t(gmm_fit$parameters$mean)
colnames(centers) <- names(data)
rownames(centers) <- paste0("Cluster_", seq_len(optimal_G))
print(round(as.data.frame(centers), 4))
cat("\n")

# Mixing proportions
cat("  Mixing Proportions:\n")
for (k in seq_len(optimal_G)) {
  cat(sprintf("    Cluster %2d: %.4f\n", k, gmm_fit$parameters$pro[k]))
}
cat("\n")

# ===================================================================
# 6. SOFT CLUSTERING -- Posterior Probabilities
# ===================================================================
cat("[6/8] SOFT CLUSTERING (POSTERIOR PROBABILITIES)\n")
cat(paste0(rep("-", 70), collapse = ""), "\n\n")

# GMM = soft clustering: setiap observasi punya probabilitas
# keanggotaan untuk SEMUA cluster (posterior probability)
posterior_probs <- gmm_fit$z # matrix: N x G
colnames(posterior_probs) <- paste0("prob_cluster_", seq_len(optimal_G))

cat(sprintf("  Posterior matrix: %d x %d\n", nrow(posterior_probs), ncol(posterior_probs)))
cat(sprintf(
  "  Row sums (should be 1.0): min=%.6f, max=%.6f\n",
  min(rowSums(posterior_probs)), max(rowSums(posterior_probs))
))

# Hard assignment = argmax of posterior (for interpretability)
hard_cluster <- gmm_fit$classification

# Uncertainty = 1 - max(posterior) per row
uncertainty <- gmm_fit$uncertainty

cat(sprintf(
  "  Uncertainty: mean=%.4f, median=%.4f, max=%.4f\n",
  mean(uncertainty), median(uncertainty), max(uncertainty)
))

# Soft vs Hard comparison: how many obs have max_prob < 0.9?
max_probs <- apply(posterior_probs, 1, max)
cat(sprintf("\n  Distribusi kepercayaan assignment:\n"))
cat(sprintf(
  "    max_prob >= 0.99: %d (%.1f%%)\n",
  sum(max_probs >= 0.99), sum(max_probs >= 0.99) / length(max_probs) * 100
))
cat(sprintf(
  "    max_prob >= 0.90: %d (%.1f%%)\n",
  sum(max_probs >= 0.90), sum(max_probs >= 0.90) / length(max_probs) * 100
))
cat(sprintf(
  "    max_prob >= 0.70: %d (%.1f%%)\n",
  sum(max_probs >= 0.70), sum(max_probs >= 0.70) / length(max_probs) * 100
))
cat(sprintf(
  "    max_prob <  0.70: %d (%.1f%%)\n",
  sum(max_probs < 0.70), sum(max_probs < 0.70) / length(max_probs) * 100
))
cat("\n")

# Combine data + posteriors + hard assignment
data_with_cluster <- cbind(
  data,
  as.data.frame(posterior_probs),
  data.frame(
    cluster = hard_cluster,
    max_prob = max_probs,
    uncertainty = uncertainty
  )
)

for (k in seq_len(optimal_G)) {
  cd <- data_with_cluster %>% filter(cluster == k)
  n <- nrow(cd)
  pct <- (n / nrow(data_with_cluster)) * 100

  cat(sprintf("  CLUSTER %d (n=%d, %.1f%%)\n", k, n, pct))

  for (feat in names(data)) {
    vals <- cd[[feat]]
    cat(sprintf(
      "    %-20s: mean=%+6.3f  sd=%.3f  [%.2f, %.2f]\n",
      feat, mean(vals), sd(vals), min(vals), max(vals)
    ))
  }
  # Show avg posterior probability for this cluster's members
  prob_col <- paste0("prob_cluster_", k)
  avg_confidence <- mean(cd[[prob_col]])
  cat(sprintf("    %-20s: %.4f\n", "avg_posterior_prob", avg_confidence))
  cat("\n")
}

# ===================================================================
# 7. Save Results
# ===================================================================
cat("[7/8] SAVING RESULTS\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")

# 7a. Save model
saveRDS(gmm_fit, "gmm/gmm_model.rds")
cat("  Saved: gmm/gmm_model.rds\n")

# 7b. PCA for viz (useful for downstream)
pca_model <- prcomp(features_mat, center = FALSE, scale. = FALSE)
saveRDS(pca_model, "gmm/pca_model.rds")
cat("  Saved: gmm/pca_model.rds\n")

# 7c. Dataset with clusters + posterior probabilities (SOFT CLUSTERING)
write_csv(data_with_cluster, "gmm/gmm_dataset.csv")
cat(sprintf(
  "  Saved: gmm/gmm_dataset.csv (%d rows x %d cols)\n",
  nrow(data_with_cluster), ncol(data_with_cluster)
))
cat("    Kolom: 3 fitur Z-scored + 15 prob_cluster_* + cluster + max_prob + uncertainty\n")
cat("    >>> INI ADALAH SOFT CLUSTERING: setiap baris punya probabilitas untuk SEMUA cluster\n")

# 7c2. Posterior matrix only (for easy downstream use)
posterior_df <- as.data.frame(posterior_probs)
posterior_df$cluster <- hard_cluster
write_csv(posterior_df, "gmm/gmm_posterior.csv")
cat(sprintf(
  "  Saved: gmm/gmm_posterior.csv (%d rows x %d cols)\n",
  nrow(posterior_df), ncol(posterior_df)
))

# 7d. Text summary
summary_lines <- c(
  "=== GMM CLUSTER SUMMARY (SOFT CLUSTERING) ===",
  sprintf("Date: %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
  sprintf("Model: %s", gmm_fit$modelName),
  sprintf("Clusters (G): %d", optimal_G),
  sprintf("BIC: %.2f", summary(gmm_fit)$bic),
  sprintf("Log-likelihood: %.2f", gmm_fit$loglik),
  sprintf("Records: %d", nrow(data_with_cluster)),
  "",
  "--- SOFT CLUSTERING INFO ---",
  "Setiap observasi memiliki posterior probability untuk SEMUA cluster.",
  sprintf(
    "Observasi dengan max_prob >= 0.99: %d (%.1f%%)",
    sum(max_probs >= 0.99), sum(max_probs >= 0.99) / length(max_probs) * 100
  ),
  sprintf(
    "Observasi dengan max_prob >= 0.90: %d (%.1f%%)",
    sum(max_probs >= 0.90), sum(max_probs >= 0.90) / length(max_probs) * 100
  ),
  sprintf(
    "Observasi dengan max_prob <  0.70: %d (%.1f%%)",
    sum(max_probs < 0.70), sum(max_probs < 0.70) / length(max_probs) * 100
  ),
  sprintf("Mean uncertainty: %.4f", mean(uncertainty)),
  "",
  "--- Cluster Distribution ---",
  ""
)

for (k in seq_len(optimal_G)) {
  cd <- data_with_cluster %>% filter(cluster == k)
  n <- nrow(cd)
  pct <- (n / nrow(data_with_cluster)) * 100
  summary_lines <- c(
    summary_lines,
    sprintf("Cluster %d: %d records (%.1f%%)", k, n, pct),
    sprintf("  tapIn_hour      : mean=%+.3f, sd=%.3f", mean(cd$tapIn_hour), sd(cd$tapIn_hour)),
    sprintf("  tapOut_hour     : mean=%+.3f, sd=%.3f", mean(cd$tapOut_hour), sd(cd$tapOut_hour)),
    sprintf("  duration_minutes: mean=%+.3f, sd=%.3f", mean(cd$duration_minutes), sd(cd$duration_minutes)),
    ""
  )
}

writeLines(summary_lines, "gmm/gmm_clusters.txt")
cat("  Saved: gmm/gmm_clusters.txt\n\n")

# ===================================================================
# 8. Visualization
# ===================================================================
cat("[8/8] GENERATING VISUALIZATION\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

# Color palette (enough for up to 15 clusters)
cluster_colors <- c(
  "#E41A1C", "#377EB8", "#4DAF4A", "#984EA3", "#FF7F00",
  "#FFFF33", "#A65628", "#F781BF", "#999999", "#66C2A5",
  "#FC8D62", "#8DA0CB", "#E78AC3", "#A6D854", "#FFD92F"
)

pdf("gmm/gmm_visualization.pdf", width = 16, height = 12)

# --- Page 1: BIC Curve ---
bic_df <- as.data.frame(as.table(bic_res[, , drop = FALSE]))
# mclustBIC prints as matrix; extract values properly
bic_mat <- matrix(bic_res, nrow = length(G_range), ncol = length(safe_models))
colnames(bic_mat) <- safe_models
rownames(bic_mat) <- G_range

bic_long <- data.frame()
for (j in seq_along(safe_models)) {
  tmp <- data.frame(
    G         = G_range,
    BIC       = bic_mat[, j],
    ModelType = safe_models[j]
  )
  bic_long <- rbind(bic_long, tmp)
}
bic_long <- bic_long[!is.na(bic_long$BIC), ]

p_bic <- ggplot(bic_long, aes(x = G, y = BIC, color = ModelType)) +
  geom_line(linewidth = 1) +
  geom_point(size = 2.5) +
  geom_vline(xintercept = best_G, linetype = "dashed", color = "red", linewidth = 0.8) +
  annotate("text",
    x = best_G + 0.3, y = max(bic_long$BIC, na.rm = TRUE),
    label = sprintf("Best: %s, G=%d", best_modelName, best_G),
    hjust = 0, color = "red", size = 4
  ) +
  scale_x_continuous(breaks = G_range) +
  labs(
    title = "BIC Comparison Across Models and Cluster Counts",
    subtitle = "Higher BIC = better model fit (mclust convention)",
    x = "Number of Clusters (G)",
    y = "BIC",
    color = "Model Type"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(size = 16, face = "bold"),
    legend.position = "bottom"
  )

print(p_bic)

# --- Page 2: 3 Pairwise Scatter Plots ---
plot_data <- data_with_cluster %>%
  mutate(cluster = factor(cluster))

p1 <- ggplot(plot_data, aes(x = tapIn_hour, y = tapOut_hour, color = cluster)) +
  geom_point(alpha = 0.3, size = 0.8) +
  scale_color_manual(values = cluster_colors[1:optimal_G]) +
  labs(
    title = "tapIn_hour vs tapOut_hour",
    x = "tapIn_hour (Z)", y = "tapOut_hour (Z)"
  ) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "none")

p2 <- ggplot(plot_data, aes(x = tapIn_hour, y = duration_minutes, color = cluster)) +
  geom_point(alpha = 0.3, size = 0.8) +
  scale_color_manual(values = cluster_colors[1:optimal_G]) +
  labs(
    title = "tapIn_hour vs duration_minutes",
    x = "tapIn_hour (Z)", y = "duration_minutes (Z)"
  ) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "none")

p3 <- ggplot(plot_data, aes(x = tapOut_hour, y = duration_minutes, color = cluster)) +
  geom_point(alpha = 0.3, size = 0.8) +
  scale_color_manual(values = cluster_colors[1:optimal_G]) +
  labs(
    title = "tapOut_hour vs duration_minutes",
    x = "tapOut_hour (Z)", y = "duration_minutes (Z)"
  ) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "none")

# Cluster size bar chart
size_df <- data.frame(
  Cluster    = factor(seq_len(optimal_G)),
  Count      = as.numeric(cluster_sizes),
  Percentage = as.numeric(cluster_sizes) / nrow(data_with_cluster) * 100
)

p4 <- ggplot(size_df, aes(x = Cluster, y = Count, fill = Cluster)) +
  geom_bar(stat = "identity", alpha = 0.8) +
  geom_text(aes(label = sprintf("%.1f%%", Percentage)), vjust = -0.5, size = 3) +
  scale_fill_manual(values = cluster_colors[1:optimal_G]) +
  labs(
    title = "Cluster Size Distribution",
    x = "Cluster", y = "Count"
  ) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "none")

grid.arrange(p1, p2, p3, p4,
  ncol = 2,
  top = grid::textGrob(
    sprintf("GMM Clustering Results '€” %s, G=%d", best_modelName, best_G),
    gp = grid::gpar(fontsize = 16, fontface = "bold")
  )
)

# --- Page 3: PCA 2D projection ---
pca_scores <- pca_model$x[, 1:2]
pca_df <- data.frame(
  PC1     = pca_scores[, 1],
  PC2     = pca_scores[, 2],
  cluster = factor(gmm_fit$classification)
)

# Variance explained
var_exp <- summary(pca_model)$importance[2, 1:2] * 100

p_pca <- ggplot(pca_df, aes(x = PC1, y = PC2, color = cluster)) +
  geom_point(alpha = 0.3, size = 0.8) +
  scale_color_manual(values = cluster_colors[1:optimal_G], name = "Cluster") +
  labs(
    title = "PCA Projection of GMM Clusters",
    subtitle = sprintf(
      "PC1 explains %.1f%%, PC2 explains %.1f%% of variance",
      var_exp[1], var_exp[2]
    ),
    x = sprintf("PC1 (%.1f%%)", var_exp[1]),
    y = sprintf("PC2 (%.1f%%)", var_exp[2])
  ) +
  theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(size = 16, face = "bold"),
    legend.position = "right"
  )

print(p_pca)

# --- Page 4: Cluster center heatmap ---
centers_df <- as.data.frame(centers)
centers_df$Cluster <- factor(rownames(centers_df))
centers_long <- tidyr::pivot_longer(centers_df,
  cols = -Cluster,
  names_to = "Feature",
  values_to = "Z_score"
)

p_heat <- ggplot(centers_long, aes(x = Feature, y = Cluster, fill = Z_score)) +
  geom_tile(color = "white", linewidth = 0.5) +
  geom_text(aes(label = sprintf("%+.2f", Z_score)), size = 3.5) +
  scale_fill_gradient2(
    low = "#2166AC", mid = "white", high = "#B2182B",
    midpoint = 0, name = "Z-score"
  ) +
  labs(
    title = "Cluster Centers Heatmap (Z-scored)",
    x = "Feature", y = "Cluster"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(size = 16, face = "bold"),
    axis.text.x = element_text(angle = 30, hjust = 1)
  )

print(p_heat)

dev.off()
cat("  Saved: gmm/gmm_visualization.pdf (4 pages)\n\n")

# ===================================================================
# DONE
# ===================================================================
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("GMM ANALYSIS COMPLETE\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")
cat(sprintf("  Model      : %s\n", gmm_fit$modelName))
cat(sprintf("  Clusters   : %d\n", optimal_G))
cat(sprintf("  Records    : %d\n", nrow(data_with_cluster)))
cat(sprintf("  Features   : 3 (tapIn_hour, tapOut_hour, duration_minutes)\n\n"))
cat("  Output Files:\n")
cat("    gmm/gmm_model.rds           Model object\n")
cat("    gmm/pca_model.rds           PCA projection model\n")
cat("    gmm/gmm_dataset.csv         Data + posteriors + cluster (SOFT)\n")
cat("    gmm/gmm_posterior.csv       Posterior probabilities matrix\n")
cat("    gmm/gmm_clusters.txt        Cluster summary\n")
cat("    gmm/gmm_visualization.pdf   Visualizations (4 pages)\n\n")
cat("  >>> GMM = SOFT CLUSTERING: Setiap baris di gmm_dataset.csv\n")
cat("      punya prob_cluster_1..prob_cluster_15 (posterior probability)\n")
cat("      cluster = argmax(posterior), max_prob = max(posterior)\n\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
