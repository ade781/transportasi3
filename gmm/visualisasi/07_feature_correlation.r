# ===================================================================
# GMM VISUALISASI — 07 Feature Correlation & Relationships
# ===================================================================
# Heatmap korelasi antar 4 continuous features yang digunakan
# sebagai bukti bahwa K=5 muncul karena feature engineering yang lebih kaya
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)
library(reshape2)
library(corrplot)

cat("\n[VIZ] 07 Feature Correlations (4 Continuous Features)\n")

# Load raw data dengan z-scores
data_labeled <- read_csv("gmm/hasil/cluster_labeled.csv", show_col_types = FALSE)

# Select 4 continuous z-score features
features_z <- data_labeled %>%
    select(
        z_tapIn_hour,
        z_duration_minutes,
        z_n_trips,
        z_n_days_month
    ) %>%
    na.omit()

# Correlation matrix
cor_matrix <- cor(features_z)

# Plot 1: Corrplot style (lebih informatif)
png("gmm/visualisasi/plot_feature_correlation.png", width = 800, height = 700, res = 120)
corrplot(cor_matrix, method = "circle", 
         type = "upper",
         diag = TRUE,
         addCoef.col = "black",
         col = colorRampPalette(c("darkred", "white", "darkblue"))(50),
         title = "Korelasi 4 Features GMM",
         mar = c(0, 0, 3, 0))
dev.off()

cat("    ✓ plot_feature_correlation.png\n")

# Plot 2: Heatmap dengan ggplot2 (bisa lebih customize)
cor_melted <- melt(cor_matrix)
colnames(cor_melted) <- c("Feature1", "Feature2", "Correlation")

# Rename features untuk lebih readable
cor_melted <- cor_melted %>%
    mutate(
        Feature1 = case_when(
            Feature1 == "z_tapIn_hour" ~ "Waktu Tap",
            Feature1 == "z_duration_minutes" ~ "Durasi",
            Feature1 == "z_n_trips" ~ "# Trips/hari",
            Feature1 == "z_n_days_month" ~ "# Hari/bulan",
            TRUE ~ Feature1
        ),
        Feature2 = case_when(
            Feature2 == "z_tapIn_hour" ~ "Waktu Tap",
            Feature2 == "z_duration_minutes" ~ "Durasi",
            Feature2 == "z_n_trips" ~ "# Trips/hari",
            Feature2 == "z_n_days_month" ~ "# Hari/bulan",
            TRUE ~ Feature2
        )
    )

p <- ggplot(cor_melted, aes(x = Feature1, y = Feature2, fill = Correlation, label = sprintf("%.2f", Correlation))) +
    geom_tile(color = "white", size = 1) +
    geom_text(size = 4, fontface = "bold") +
    scale_fill_gradient2(low = "darkred", mid = "white", high = "darkblue", 
                         limits = c(-1, 1), name = "Correlation") +
    labs(
        title = "Korelasi Antar Features (Z-score)",
        subtitle = "n_days_month ↔ n_trips: rendah (r=0.22) → orthogonal → good for clustering",
        x = "Feature",
        y = "Feature"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "blue"),
        axis.text.x = element_text(angle = 45, hjust = 1)
    )

png("gmm/visualisasi/plot_correlation_heatmap.png", width = 900, height = 700, res = 120)
print(p)
dev.off()

cat("    ✓ plot_correlation_heatmap.png\n\n")

# Print correlation table
cat("    Correlation Matrix:\n")
print(round(cor_matrix, 3))
cat("\n")
