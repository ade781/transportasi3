# ===================================================================
# GAUSSIAN MIXTURE MODEL - PASSENGER SEGMENTATION
# ===================================================================
# GMM = Probabilistic Clustering
# Setiap data point punya PROBABILITAS untuk masuk ke setiap cluster
# Menggunakan Gaussian Distribution (mean + covariance)
#
# Output:
#   - gmm_dataset.csv  (user profiles + cluster + probabilitas)
#   - 8 visualisasi PNG
#   - gmm_model.rds    (fitted model)
# ===================================================================

library(dplyr)
library(readr)
library(tidyr)
library(ggplot2)
library(mclust)

setwd("gmm")

cat("\n========== GMM PASSENGER SEGMENTATION ==========\n\n")

# =====================================================================
# 1. LOAD & CREATE USER PROFILES
# =====================================================================
cat("Step 1: Loading and creating user profiles...\n")

data <- read_csv("../tj180_cleaned.csv", show_col_types = FALSE)

user_profiles <- data %>%
  mutate(
    hour_num = case_when(
      hour_category == "Pagi" ~ 1, hour_category == "Siang" ~ 2,
      hour_category == "Sore" ~ 3, hour_category == "Malam" ~ 4
    ),
    is_weekend = if_else(day_type == "Weekend", 1, 0),
    trip_dur = if_else(is.na(trip_duration_min), median(trip_duration_min, na.rm = TRUE), trip_duration_min),
    pay_amt = if_else(is.na(payAmount), median(payAmount, na.rm = TRUE), payAmount)
  ) %>%
  group_by(payCardID) %>%
  summarise(
    avg_payment = mean(pay_amt),
    n_trips = n(),
    avg_duration = mean(trip_dur),
    pref_morning = mean(hour_num == 1),
    pref_evening = mean(hour_num == 3),
    pref_night = mean(hour_num == 4),
    weekend_ratio = mean(is_weekend),
    unique_corridors = n_distinct(corridorID),
    .groups = "drop"
  ) %>%
  filter(n_trips >= 5)

cat("  Total users (min 5 trips):", nrow(user_profiles), "\n")
cat("  Features: 8\n\n")

# =====================================================================
# 2. PCA DIMENSIONALITY REDUCTION
# =====================================================================
cat("Step 2: PCA for dimensionality reduction...\n")

features <- user_profiles %>% select(-payCardID)
features_scaled <- scale(features)

pca_result <- prcomp(features_scaled)
cum_var <- cumsum(pca_result$sdev^2 / sum(pca_result$sdev^2))

# Use components that explain >= 85% variance
n_pcs <- which(cum_var >= 0.85)[1]
cat("  PCA components selected:", n_pcs, "(explains", round(cum_var[n_pcs]*100, 1), "% variance)\n")

pca_data <- pca_result$x[, 1:n_pcs]
cat("  Dimensionality reduced from", ncol(features), "to", n_pcs, "\n\n")

# =====================================================================
# 3. FIT GMM USING MCLUST (PROBABILISTIC)
# =====================================================================
cat("Step 3: Fitting Gaussian Mixture Model...\n")
cat("  Testing models G=2 to G=8...\n")

# Mclust automatically selects best model type & number of components
gmm_model <- Mclust(pca_data, G = 2:8)

cat("  Best model:", gmm_model$modelName, "\n")
cat("  Optimal clusters:", gmm_model$G, "\n")
cat("  BIC:", round(gmm_model$BIC, 2), "\n")
cat("  Log-likelihood:", round(gmm_model$loglik, 2), "\n\n")

# =====================================================================
# 4. EXTRACT PROBABILITIES (CORE GMM FEATURE)
# =====================================================================
cat("Step 4: Extracting posterior probabilities...\n")

# gmm_model$z = posterior probability matrix (n x k)
# Each row sums to 1.0
prob_matrix <- gmm_model$z
colnames(prob_matrix) <- paste0("prob_cluster_", 1:gmm_model$G)

# Add cluster assignment, probabilities, and uncertainty
user_profiles$cluster <- gmm_model$classification
user_profiles$uncertainty <- round(gmm_model$uncertainty, 4)

# Add probability for each cluster
for (k in 1:gmm_model$G) {
  user_profiles[[paste0("prob_cluster_", k)]] <- round(prob_matrix[, k], 4)
}

cat("  Probability columns added:", gmm_model$G, "clusters\n")
cat("  Mean uncertainty:", round(mean(gmm_model$uncertainty), 4), "\n")
cat("  Max uncertainty:", round(max(gmm_model$uncertainty), 4), "\n\n")

# =====================================================================
# 5. SAVE RESULTS
# =====================================================================
cat("Step 5: Saving results...\n")

write_csv(user_profiles, "gmm_dataset.csv")
saveRDS(gmm_model, "gmm_model.rds")
saveRDS(pca_result, "pca_model.rds")

cat("  Saved: gmm_dataset.csv (", nrow(user_profiles), "rows x", ncol(user_profiles), "cols)\n")
cat("  Saved: gmm_model.rds\n")
cat("  Saved: pca_model.rds\n\n")

# Show sample row with probabilities
cat("Sample data with probabilities:\n")
print(head(user_profiles %>% select(payCardID, cluster, uncertainty, starts_with("prob_")), 5))
cat("\n")

# =====================================================================
# 6. CLUSTER SUMMARY
# =====================================================================
cat("Step 6: Cluster Summary\n")
cat(paste0(rep("-", 60), collapse=""), "\n")

cluster_summary <- user_profiles %>%
  group_by(cluster) %>%
  summarise(
    n_users = n(),
    pct = round(n() / nrow(user_profiles) * 100, 1),
    avg_trips = round(mean(n_trips), 1),
    avg_payment = round(mean(avg_payment)),
    avg_duration = round(mean(avg_duration), 1),
    avg_routes = round(mean(unique_corridors), 1),
    avg_uncertainty = round(mean(uncertainty), 4),
    .groups = "drop"
  )

print(cluster_summary)
cat("\n")

# =====================================================================
# 7. VISUALIZATIONS
# =====================================================================
cat("Creating visualizations...\n")

# --- VIZ 1: BIC Plot (Model Selection) ---
png("1_bic_model_selection.png", width = 900, height = 600, res = 100)
plot(gmm_model, what = "BIC", main = "BIC - Model Selection")
dev.off()
cat("  ✓ 1_bic_model_selection.png\n")

# --- VIZ 2: GMM Classification (PCA space) ---
png("2_gmm_classification.png", width = 900, height = 600, res = 100)
plot(gmm_model, what = "classification", main = "GMM Classification (PCA Space)")
dev.off()
cat("  ✓ 2_gmm_classification.png\n")

# --- VIZ 3: GMM Uncertainty ---
png("3_gmm_uncertainty.png", width = 900, height = 600, res = 100)
plot(gmm_model, what = "uncertainty", main = "GMM Uncertainty")
dev.off()
cat("  ✓ 3_gmm_uncertainty.png\n")

# --- VIZ 4: GMM Density ---
png("4_gmm_density.png", width = 900, height = 600, res = 100)
plot(gmm_model, what = "density", main = "GMM Density Contours")
dev.off()
cat("  ✓ 4_gmm_density.png\n")

# --- VIZ 5: Cluster Distribution ---
p5 <- ggplot(user_profiles, aes(x = factor(cluster), fill = factor(cluster))) +
  geom_bar() +
  geom_text(stat = "count", aes(label = after_stat(count)), vjust = -0.5) +
  scale_fill_brewer(palette = "Set2") +
  labs(title = "Cluster Distribution", x = "Cluster", y = "Users") +
  theme_minimal() + theme(legend.position = "none", plot.title = element_text(face = "bold"))

png("5_cluster_distribution.png", width = 800, height = 500, res = 100)
print(p5)
dev.off()
cat("  ✓ 5_cluster_distribution.png\n")

# --- VIZ 6: Uncertainty Distribution ---
p6 <- ggplot(user_profiles, aes(x = uncertainty, fill = factor(cluster))) +
  geom_histogram(bins = 50, alpha = 0.7) +
  scale_fill_brewer(palette = "Set2", name = "Cluster") +
  labs(title = "Uncertainty Distribution per Cluster",
       subtitle = "Lower = more confident assignment",
       x = "Uncertainty", y = "Count") +
  theme_minimal() + theme(plot.title = element_text(face = "bold"))

png("6_uncertainty_distribution.png", width = 900, height = 600, res = 100)
print(p6)
dev.off()
cat("  ✓ 6_uncertainty_distribution.png\n")

# --- VIZ 7: Feature Comparison by Cluster (Radar-style) ---
cluster_means <- user_profiles %>%
  group_by(cluster) %>%
  summarise(across(c(avg_payment, n_trips, avg_duration, 
                     pref_morning, pref_evening, pref_night,
                     weekend_ratio, unique_corridors), mean),
            .groups = "drop") %>%
  pivot_longer(-cluster, names_to = "feature", values_to = "value") %>%
  # Scale per feature for comparison
  group_by(feature) %>%
  mutate(scaled_value = (value - min(value)) / (max(value) - min(value) + 0.001)) %>%
  ungroup()

p7 <- ggplot(cluster_means, aes(x = feature, y = scaled_value, fill = factor(cluster))) +
  geom_col(position = "dodge", alpha = 0.8) +
  scale_fill_brewer(palette = "Set2", name = "Cluster") +
  labs(title = "Feature Comparison by Cluster (Scaled 0-1)",
       x = "", y = "Scaled Value") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        plot.title = element_text(face = "bold"))

png("7_feature_comparison.png", width = 1000, height = 600, res = 100)
print(p7)
dev.off()
cat("  ✓ 7_feature_comparison.png\n")

# --- VIZ 8: Probability Heatmap (Top 20 uncertain users) ---
top_uncertain <- user_profiles %>%
  arrange(desc(uncertainty)) %>%
  head(30) %>%
  select(payCardID, starts_with("prob_")) %>%
  pivot_longer(-payCardID, names_to = "cluster_prob", values_to = "probability") %>%
  mutate(cluster_prob = gsub("prob_cluster_", "C", cluster_prob))

p8 <- ggplot(top_uncertain, aes(x = cluster_prob, y = payCardID, fill = probability)) +
  geom_tile() +
  scale_fill_gradient2(low = "white", mid = "orange", high = "red", midpoint = 0.5,
                       name = "Probability") +
  geom_text(aes(label = round(probability, 2)), size = 3) +
  labs(title = "Posterior Probabilities - Top 30 Most Uncertain Users",
       subtitle = "GMM assigns probability to EACH cluster, not hard assignment",
       x = "Cluster", y = "User ID") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold"),
        axis.text.y = element_text(size = 6))

png("8_probability_heatmap.png", width = 900, height = 800, res = 100)
print(p8)
dev.off()
cat("  ✓ 8_probability_heatmap.png\n")

cat("\n✓ All 8 visualizations created!\n")
cat("\n========== GMM ANALYSIS COMPLETED ==========\n")
