# ===================================================================
# VISUALISASI TAMBAHAN
# ===================================================================
# Tambahan visualisasi untuk memperkaya presentasi skripsi:
# - Data Prep: boxplot per fitur, summary statistics table
# - GMM: soft clustering (posterior probability), mixing proportions,
#         entropy, silhouette-like, 3D perspective
# - ARM: network graph, cluster-waktu mosaic, lift heatmap
#
# Output: masing-masing subfolder di visualisasi/
# ===================================================================

library(readr)
library(dplyr)
library(ggplot2)
library(gridExtra)
library(tidyr)
library(scales)
library(mclust)
library(arules)
library(RColorBrewer)

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI TAMBAHAN\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")

# ===================================================================
# A. TAMBAHAN DATA PREPARATION
# ===================================================================
cat("=== [A] TAMBAHAN DATA PREPARATION ===\n\n")
OUT_DP <- "visualisasi/v_data_prep"

raw <- read_csv("tj180.csv", show_col_types = FALSE)
s6 <- read_csv("data_preparation/csv_outputs/step6.csv", show_col_types = FALSE)
s7 <- read_csv("tj180_final.csv", show_col_types = FALSE)

# A1. Boxplot Fitur Before Normalization
cat("[A1] Boxplot fitur sebelum normalisasi\n")
box_df <- s6 %>%
  select(tapIn_hour, tapOut_hour, duration_minutes) %>%
  pivot_longer(everything(), names_to = "Feature", values_to = "Value")

p <- ggplot(box_df, aes(x = Feature, y = Value, fill = Feature)) +
  geom_boxplot(alpha = 0.7, outlier.size = 0.3) +
  scale_fill_manual(values = c("#377EB8", "#E41A1C", "#4DAF4A")) +
  labs(title = "Boxplot Fitur Sebelum Normalisasi (Step 6)",
       subtitle = sprintf("N = %s", format(nrow(s6), big.mark = ",")),
       x = "", y = "Value (original scale)") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"), legend.position = "none")
ggsave(file.path(OUT_DP, "10_boxplot_before_norm.png"), p,
       width = 8, height = 6, dpi = 150)
cat("  Saved: 10_boxplot_before_norm.png\n")

# A2. Boxplot Fitur After Normalization (Z-scored)
cat("[A2] Boxplot fitur setelah normalisasi\n")
box_z <- s7 %>%
  pivot_longer(everything(), names_to = "Feature", values_to = "Value")

p <- ggplot(box_z, aes(x = Feature, y = Value, fill = Feature)) +
  geom_boxplot(alpha = 0.7, outlier.size = 0.3) +
  scale_fill_manual(values = c("#377EB8", "#E41A1C", "#4DAF4A")) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "gray40") +
  labs(title = "Boxplot Fitur Setelah Normalisasi Z-Score (Step 7)",
       subtitle = "Centered at 0, unit variance",
       x = "", y = "Z-score") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"), legend.position = "none")
ggsave(file.path(OUT_DP, "10_boxplot_after_norm.png"), p,
       width = 8, height = 6, dpi = 150)
cat("  Saved: 10_boxplot_after_norm.png\n")

# A3. Summary Statistics Table (as image)
cat("[A3] Summary statistics table\n")
stats_df <- s6 %>%
  select(tapIn_hour, tapOut_hour, duration_minutes) %>%
  pivot_longer(everything(), names_to = "Feature") %>%
  group_by(Feature) %>%
  summarise(
    N = n(),
    Mean = round(mean(value), 2),
    SD = round(sd(value), 2),
    Min = round(min(value), 2),
    Q1 = round(quantile(value, 0.25), 2),
    Median = round(median(value), 2),
    Q3 = round(quantile(value, 0.75), 2),
    Max = round(max(value), 2),
    .groups = "drop"
  )

# Save as image using tableGrob
library(grid)
g <- tableGrob(stats_df, rows = NULL,
               theme = ttheme_minimal(base_size = 10))
p <- ggplot() + annotation_custom(g) + theme_void() +
  labs(title = "Statistik Deskriptif Fitur (Step 6, Before Z-Score)") +
  theme(plot.title = element_text(face = "bold", size = 13, hjust = 0.5))
ggsave(file.path(OUT_DP, "10_summary_stats_table.png"), p,
       width = 12, height = 3.5, dpi = 150)
cat("  Saved: 10_summary_stats_table.png\n")

# A4. Violin plot per feature
cat("[A4] Violin plot per feature\n")
p <- ggplot(box_df, aes(x = Feature, y = Value, fill = Feature)) +
  geom_violin(alpha = 0.7, trim = TRUE) +
  geom_boxplot(width = 0.15, fill = "white", alpha = 0.8) +
  scale_fill_manual(values = c("#377EB8", "#E41A1C", "#4DAF4A")) +
  labs(title = "Violin Plot Fitur (Step 6, Original Scale)",
       x = "", y = "Value") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"), legend.position = "none")
ggsave(file.path(OUT_DP, "10_violin_features.png"), p,
       width = 8, height = 6, dpi = 150)
cat("  Saved: 10_violin_features.png\n")

# A5. Daily trip count (per tanggal April 2023)
cat("[A5] Daily trip count\n")
daily <- s6 %>%
  mutate(date = as.Date(tapInDate)) %>%
  dplyr::count(date)
daily$day_type <- ifelse(as.integer(format(daily$date, "%u")) <= 5,
                         "Weekday", "Weekend")

p <- ggplot(daily, aes(x = date, y = n, fill = day_type)) +
  geom_bar(stat = "identity", alpha = 0.8) +
  scale_fill_manual(values = c("Weekday" = "#377EB8", "Weekend" = "#E41A1C"),
                    name = "Tipe Hari") +
  scale_x_date(date_breaks = "2 days", date_labels = "%d/%m") +
  scale_y_continuous(labels = comma) +
  labs(title = "Jumlah Perjalanan per Hari (April 2023)",
       subtitle = sprintf("Total: %s transaksi", format(nrow(s6), big.mark = ",")),
       x = "Tanggal", y = "Jumlah Trip") +
  theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold"),
        axis.text.x = element_text(angle = 45, hjust = 1))
ggsave(file.path(OUT_DP, "10_daily_trips.png"), p,
       width = 14, height = 6, dpi = 150)
cat("  Saved: 10_daily_trips.png\n")

# A6. Hourly distribution (jam sibuk)
cat("[A6] Hourly distribution\n")
hourly <- s6 %>%
  mutate(hour_bin = floor(tapIn_hour)) %>%
  dplyr::count(hour_bin)

p <- ggplot(hourly, aes(x = factor(hour_bin), y = n)) +
  geom_bar(stat = "identity", fill = "#377EB8", alpha = 0.8) +
  geom_text(aes(label = format(n, big.mark = ",")), vjust = -0.3, size = 3) +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
  labs(title = "Distribusi Jam Keberangkatan (Hourly)",
       subtitle = "Jam berapa yang paling ramai?",
       x = "Jam (floor)", y = "Jumlah Trip") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_DP, "10_hourly_distribution.png"), p,
       width = 12, height = 6, dpi = 150)
cat("  Saved: 10_hourly_distribution.png\n\n")

# ===================================================================
# B. TAMBAHAN GMM (SOFT CLUSTERING)
# ===================================================================
cat("=== [B] TAMBAHAN GMM (SOFT CLUSTERING) ===\n\n")
OUT_GMM <- "visualisasi/v_gmm"

gmm_model <- readRDS("gmm/gmm_model.rds")
gmm_data <- read_csv("gmm/gmm_dataset.csv", show_col_types = FALSE)
k <- gmm_model$G

cluster_colors <- colorRampPalette(brewer.pal(12, "Set3"))(k)

# B1. Posterior Probability Distribution (Histograms)
cat("[B1] Posterior probability distribution\n")
p <- ggplot(gmm_data, aes(x = max_prob)) +
  geom_histogram(bins = 50, fill = "#377EB8", alpha = 0.7, color = "white") +
  geom_vline(xintercept = 0.5, linetype = "dashed", color = "red") +
  geom_vline(xintercept = 0.9, linetype = "dashed", color = "#4DAF4A") +
  annotate("text", x = 0.52, y = Inf, vjust = 2, label = "threshold 0.5",
           color = "red", size = 3.5) +
  annotate("text", x = 0.92, y = Inf, vjust = 2, label = "conf ≥ 90%",
           color = "#4DAF4A", size = 3.5) +
  labs(title = "Distribusi Posterior Probability Maximum (Soft Clustering)",
       subtitle = sprintf(
         "≥90%%: %s obs (%.1f%%) | <70%%: %s obs (%.1f%%)",
         format(sum(gmm_data$max_prob >= 0.9), big.mark = ","),
         sum(gmm_data$max_prob >= 0.9) / nrow(gmm_data) * 100,
         format(sum(gmm_data$max_prob < 0.7), big.mark = ","),
         sum(gmm_data$max_prob < 0.7) / nrow(gmm_data) * 100
       ),
       x = "Max Posterior Probability", y = "Frequency") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_GMM, "09_posterior_distribution.png"), p,
       width = 10, height = 6, dpi = 150)
cat("  Saved: 09_posterior_distribution.png\n")

# B2. Posterior per Cluster (boxplot)
cat("[B2] Posterior probability per cluster\n")
p <- ggplot(gmm_data, aes(x = factor(cluster), y = max_prob,
                            fill = factor(cluster))) +
  geom_boxplot(outlier.size = 0.3, alpha = 0.7) +
  scale_fill_manual(values = cluster_colors) +
  geom_hline(yintercept = 0.9, linetype = "dashed", color = "red") +
  labs(title = "Posterior Probability per Cluster (Soft Clustering)",
       subtitle = "Garis merah = threshold 90% confidence",
       x = "Cluster", y = "Max Posterior Probability") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"), legend.position = "none")
ggsave(file.path(OUT_GMM, "09_posterior_per_cluster.png"), p,
       width = 12, height = 6, dpi = 150)
cat("  Saved: 09_posterior_per_cluster.png\n")

# B3. Mixing Proportions (Pie chart style - bar chart)
cat("[B3] Mixing proportions\n")
mix_df <- data.frame(
  Cluster = factor(1:k),
  Proportion = gmm_model$parameters$pro
)

p <- ggplot(mix_df, aes(x = Cluster, y = Proportion, fill = Cluster)) +
  geom_bar(stat = "identity", alpha = 0.8) +
  geom_text(aes(label = sprintf("%.1f%%", Proportion * 100)),
            vjust = -0.3, size = 3.5) +
  scale_fill_manual(values = cluster_colors) +
  scale_y_continuous(labels = percent, expand = expansion(mult = c(0, 0.12))) +
  labs(title = "GMM Mixing Proportions (π_k)",
       subtitle = "Proporsi campuran model - prior probability tiap cluster",
       x = "Cluster", y = "Mixing Proportion (π)") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"), legend.position = "none")
ggsave(file.path(OUT_GMM, "09_mixing_proportions.png"), p,
       width = 12, height = 6, dpi = 150)
cat("  Saved: 09_mixing_proportions.png\n")

# B4. Entropy per observation (soft clustering quality)
cat("[B4] Entropy distribution\n")
# Entropy: H = -sum(p_k * log(p_k)) for each observation
prob_cols <- grep("^prob_cluster_", names(gmm_data), value = TRUE)
probs_mat <- as.matrix(gmm_data[, prob_cols])
# Avoid log(0)
probs_safe <- pmax(probs_mat, 1e-15)
entropy <- -rowSums(probs_safe * log2(probs_safe))
max_entropy <- log2(k)

gmm_data$entropy <- entropy

p <- ggplot(gmm_data, aes(x = entropy)) +
  geom_histogram(bins = 50, fill = "#984EA3", alpha = 0.7, color = "white") +
  geom_vline(xintercept = max_entropy * 0.5, linetype = "dashed", color = "red") +
  annotate("text", x = max_entropy * 0.52, y = Inf, vjust = 2,
           label = sprintf("50%% max entropy (%.2f)", max_entropy * 0.5),
           color = "red", size = 3.5) +
  labs(title = "Distribusi Entropy per Observasi (Soft Clustering)",
       subtitle = sprintf(
         "Entropy rendah = assignment jelas | Max possible = %.2f bits (log2(%d))\nMean = %.3f | Median = %.3f",
         max_entropy, k, mean(entropy), median(entropy)
       ),
       x = "Entropy (bits)", y = "Frequency") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_GMM, "09_entropy_distribution.png"), p,
       width = 10, height = 6, dpi = 150)
cat("  Saved: 09_entropy_distribution.png\n")

# B5. Soft Cluster Overlap: PCA scatter with transparency = uncertainty
cat("[B5] PCA scatter with uncertainty\n")
pca_model <- readRDS("gmm/pca_model.rds")
pca_scores <- predict(pca_model, as.matrix(s7))
ve <- summary(pca_model)$importance[2, 1:2] * 100

set.seed(42)
idx <- sample(nrow(gmm_data), min(25000, nrow(gmm_data)))

pca_unc <- data.frame(
  PC1 = pca_scores[idx, 1],
  PC2 = pca_scores[idx, 2],
  Cluster = factor(gmm_data$cluster[idx]),
  Uncertainty = gmm_data$uncertainty[idx]
)

p <- ggplot(pca_unc, aes(x = PC1, y = PC2, color = Cluster,
                          alpha = 1 - Uncertainty)) +
  geom_point(size = 0.6) +
  scale_color_manual(values = cluster_colors) +
  scale_alpha_continuous(range = c(0.05, 0.8), name = "Confidence") +
  labs(title = "PCA Scatter: Transparansi = Uncertainty (Soft Clustering)",
       subtitle = sprintf("Titik transparan = observasi ambigu | PC1: %.1f%%, PC2: %.1f%%",
                          ve[1], ve[2]),
       x = sprintf("PC1 (%.1f%%)", ve[1]),
       y = sprintf("PC2 (%.1f%%)", ve[2])) +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold")) +
  guides(color = guide_legend(override.aes = list(size = 3, alpha = 1)))
ggsave(file.path(OUT_GMM, "09_pca_uncertainty.png"), p,
       width = 12, height = 8, dpi = 150)
cat("  Saved: 09_pca_uncertainty.png\n")

# B6. Soft assignment example: Top-2 probabilities
cat("[B6] Top-2 cluster probabilities scatter\n")
top2 <- t(apply(probs_mat, 1, function(row) {
  sorted <- sort(row, decreasing = TRUE)
  c(p1 = sorted[1], p2 = sorted[2])
}))
top2_df <- data.frame(
  first_prob = top2[, 1],
  second_prob = top2[, 2],
  cluster = factor(gmm_data$cluster)
)

set.seed(42)
idx2 <- sample(nrow(top2_df), min(20000, nrow(top2_df)))

p <- ggplot(top2_df[idx2, ], aes(x = first_prob, y = second_prob,
                                   color = cluster)) +
  geom_point(alpha = 0.3, size = 0.5) +
  scale_color_manual(values = cluster_colors) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "gray50") +
  labs(title = "Top-1 vs Top-2 Posterior Probability",
       subtitle = "Titik dekat garis diagonal = observasi ambivalent (antara 2 cluster)",
       x = "Prob cluster teratas (1st)", y = "Prob cluster ke-2 (2nd)") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold")) +
  guides(color = guide_legend(override.aes = list(size = 3, alpha = 1)))
ggsave(file.path(OUT_GMM, "09_top2_probabilities.png"), p,
       width = 12, height = 8, dpi = 150)
cat("  Saved: 09_top2_probabilities.png\n")

# B7. Confusion Heatmap: Posterior probability matrix (avg per cluster pair)
cat("[B7] Avg posterior probability heatmap\n")
avg_post <- data.frame(cluster = gmm_data$cluster, probs_mat) %>%
  group_by(cluster) %>%
  summarise(across(everything(), mean), .groups = "drop")
avg_post_long <- avg_post %>%
  pivot_longer(-cluster, names_to = "prob_cluster", values_to = "avg_prob") %>%
  mutate(prob_cluster = gsub("prob_cluster_", "C", prob_cluster))

p <- ggplot(avg_post_long, aes(x = prob_cluster, y = factor(cluster),
                                fill = avg_prob)) +
  geom_tile(color = "white") +
  geom_text(aes(label = ifelse(avg_prob > 0.01,
                                sprintf("%.2f", avg_prob), "")),
            size = 2.5) +
  scale_fill_gradient(low = "white", high = "#2166AC", name = "Avg Prob") +
  labs(title = "Rata-rata Posterior Probability: Cluster Assigned (baris) vs Semua Cluster (kolom)",
       subtitle = "Diagonal tinggi = assignment jelas. Off-diagonal = overlap antar cluster",
       x = "Posterior Probability untuk Cluster...", y = "Assigned Cluster") +
  theme_minimal(base_size = 10) +
  theme(plot.title = element_text(face = "bold", size = 11),
        axis.text.x = element_text(angle = 45, hjust = 1))
ggsave(file.path(OUT_GMM, "09_posterior_heatmap.png"), p,
       width = 14, height = 8, dpi = 150)
cat("  Saved: 09_posterior_heatmap.png\n\n")

# ===================================================================
# C. TAMBAHAN ARM
# ===================================================================
cat("=== [C] TAMBAHAN ARM ===\n\n")
OUT_ARM <- "visualisasi/v_arm"

arm_data <- read_csv("arm/arm_dataset.csv", show_col_types = FALSE)
arm_rules <- readRDS("arm/arm_rules.rds")
arm_trans <- readRDS("arm/arm_transactions.rds")

# C1. Grouped Bar: Waktu Berangkat x Tipe Hari
cat("[C1] Waktu berangkat x tipe hari\n")
cross1 <- arm_data %>%
  dplyr::count(waktu_berangkat, tipe_hari, name = "n")

p <- ggplot(cross1, aes(x = waktu_berangkat, y = n, fill = tipe_hari)) +
  geom_bar(stat = "identity", position = "dodge", alpha = 0.8) +
  geom_text(aes(label = format(n, big.mark = ",")),
            position = position_dodge(width = 0.9), vjust = -0.3, size = 3) +
  scale_fill_manual(values = c("Weekday" = "#377EB8", "Weekend" = "#E41A1C"),
                    name = "Tipe Hari") +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
  labs(title = "Distribusi Waktu Berangkat: Weekday vs Weekend",
       x = "Waktu Berangkat", y = "Jumlah Trip") +
  theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold"),
        axis.text.x = element_text(angle = 30, hjust = 1))
ggsave(file.path(OUT_ARM, "09_waktu_weekday_weekend.png"), p,
       width = 12, height = 6, dpi = 150)
cat("  Saved: 09_waktu_weekday_weekend.png\n")

# C2. Lift vs Confidence (alternative scatter)
cat("[C2] Lift vs Confidence scatter\n")
rules_df <- data.frame(
  support = quality(arm_rules)$support,
  confidence = quality(arm_rules)$confidence,
  lift = quality(arm_rules)$lift,
  length = size(arm_rules)
)

p <- ggplot(rules_df, aes(x = confidence, y = lift,
                           color = factor(length), size = support)) +
  geom_point(alpha = 0.6) +
  scale_color_brewer(palette = "Set1", name = "Panjang\nRule") +
  scale_size_continuous(range = c(1, 6), name = "Support") +
  geom_hline(yintercept = 1, linetype = "dashed", color = "gray50") +
  labs(title = "Lift vs Confidence (per Panjang Rule)",
       subtitle = "Garis putus: lift = 1 (no association)",
       x = "Confidence", y = "Lift") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_ARM, "09_lift_confidence.png"), p,
       width = 10, height = 7, dpi = 150)
cat("  Saved: 09_lift_confidence.png\n")

# C3. Top 10 Rules yang melibatkan cluster tertentu
cat("[C3] Top rules per cluster\n")
rules_full <- as(arm_rules, "data.frame")
# Find rules where RHS is a cluster
cluster_rules <- rules_full %>%
  filter(grepl("segmen_gmm=Cluster_", rules)) %>%
  mutate(rhs_cluster = gsub(".*=> \\{segmen_gmm=(Cluster_\\d+)\\}", "\\1", rules)) %>%
  group_by(rhs_cluster) %>%
  slice_max(lift, n = 3) %>%
  ungroup() %>%
  arrange(desc(lift)) %>%
  head(30)

cluster_rules$rules <- factor(cluster_rules$rules,
                               levels = rev(cluster_rules$rules))

p <- ggplot(cluster_rules, aes(x = rules, y = lift, fill = rhs_cluster)) +
  geom_bar(stat = "identity", alpha = 0.8) +
  coord_flip() +
  labs(title = "Top 3 Rules per Cluster (RHS = Cluster)",
       subtitle = "Rules terkuat yang mengasosiasikan atribut ke cluster tertentu",
       x = "", y = "Lift", fill = "Target\nCluster") +
  theme_minimal(base_size = 9) +
  theme(plot.title = element_text(face = "bold", size = 12),
        axis.text.y = element_text(size = 7))
ggsave(file.path(OUT_ARM, "09_top_rules_per_cluster.png"), p,
       width = 16, height = 12, dpi = 150)
cat("  Saved: 09_top_rules_per_cluster.png\n")

# C4. Tipe Hari x Cluster Heatmap
cat("[C4] Tipe hari x cluster heatmap\n")
cross_day <- arm_data %>%
  dplyr::count(segmen_gmm, tipe_hari) %>%
  group_by(segmen_gmm) %>%
  mutate(pct = n / sum(n) * 100)

p <- ggplot(cross_day, aes(x = tipe_hari, y = segmen_gmm, fill = pct)) +
  geom_tile(color = "white", linewidth = 0.5) +
  geom_text(aes(label = sprintf("%.1f%%", pct)), size = 4) +
  scale_fill_gradient(low = "#F7F7F7", high = "#4DAF4A",
                      name = "% per cluster") +
  labs(title = "Proporsi Weekday/Weekend per Cluster",
       x = "Tipe Hari", y = "GMM Cluster") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_ARM, "09_tipehari_cluster_heatmap.png"), p,
       width = 8, height = 8, dpi = 150)
cat("  Saved: 09_tipehari_cluster_heatmap.png\n")

# C5. Support distribution histogram
cat("[C5] Support distribution\n")
p <- ggplot(rules_df, aes(x = support)) +
  geom_histogram(bins = 40, fill = "#FF7F00", alpha = 0.7, color = "white") +
  labs(title = "Distribusi Support pada Association Rules",
       subtitle = sprintf("%d rules | min_support = 0.02",
                          nrow(rules_df)),
       x = "Support", y = "Frequency") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_ARM, "09_support_distribution.png"), p,
       width = 8, height = 5, dpi = 150)
cat("  Saved: 09_support_distribution.png\n")

# C6. Cluster x Waktu Tiba Heatmap
cat("[C6] Cluster x Waktu Tiba heatmap\n")
cross_tiba <- arm_data %>%
  dplyr::count(segmen_gmm, waktu_tiba) %>%
  group_by(segmen_gmm) %>%
  mutate(pct = n / sum(n) * 100)

p <- ggplot(cross_tiba, aes(x = waktu_tiba, y = segmen_gmm, fill = pct)) +
  geom_tile(color = "white", linewidth = 0.5) +
  geom_text(aes(label = sprintf("%.0f%%", pct)), size = 3) +
  scale_fill_gradient(low = "#F7F7F7", high = "#377EB8",
                      name = "% per cluster") +
  labs(title = "Heatmap: GMM Cluster x Waktu Tiba",
       x = "Waktu Tiba", y = "GMM Cluster") +
  theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold"),
        axis.text.x = element_text(angle = 30, hjust = 1))
ggsave(file.path(OUT_ARM, "09_cluster_waktu_tiba_heatmap.png"), p,
       width = 12, height = 8, dpi = 150)
cat("  Saved: 09_cluster_waktu_tiba_heatmap.png\n")

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI TAMBAHAN SELESAI\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat(sprintf("  v_data_prep : +6 files\n"))
cat(sprintf("  v_gmm       : +7 files (soft clustering)\n"))
cat(sprintf("  v_arm       : +6 files\n\n"))
