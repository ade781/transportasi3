# ===================================================================
# GMM VISUALISASI — 09 Radar/Spider Chart: Cluster Behavioral Profile
# ===================================================================
# Radar chart (alternative ggplot2 version) menampilkan 6 dimensi profil
# per cluster untuk visualisasi komprehensif perilaku setiap segment
# ===================================================================

library(dplyr)
library(ggplot2)
library(readr)
library(tidyr)
library(tibble)

cat("\n[VIZ] 09 Cluster Behavioral Radar/Spider Chart\n")

# Load cluster profiles
profiles <- read_csv("gmm/hasil/cluster_profiles.csv", show_col_types = FALSE)

# Select key normalized features for radar (scale 0-100)
radar_data <- profiles %>%
    select(cluster, label, 
           mean_tapIn_hour, mean_duration_min, mean_n_trips, mean_n_days_month,
           pct_commuter, pct_weekend) %>%
    mutate(
        # Normalize to 0-100 scale (roughly)
        tap_idx      = (mean_tapIn_hour / 24) * 100,              # 0-24 jam → 0-100
        duration_idx = min(mean_duration_min / 100 * 100, 100),   # normalize ke 100
        trips_idx    = mean_n_trips / 6.5 * 100,                  # max ~6.5 trips → 100
        days_idx     = mean_n_days_month / 29 * 100,              # max ~29 days → 100
        commuter_idx = pct_commuter,                              # already 0-100
        weekend_idx  = pct_weekend                                # already 0-100
    ) %>%
    select(cluster, label, tap_idx, duration_idx, trips_idx, days_idx, commuter_idx, weekend_idx)

# Convert to long format for ggplot
radar_long <- radar_data %>%
    pivot_longer(
        cols = ends_with("_idx"),
        names_to = "metric",
        values_to = "value"
    ) %>%
    mutate(
        metric = case_when(
            metric == "tap_idx"      ~ "Waktu Tap-in",
            metric == "duration_idx" ~ "Durasi Perjalanan",
            metric == "trips_idx"    ~ "Trips/Hari",
            metric == "days_idx"     ~ "Hari/Bulan",
            metric == "commuter_idx" ~ "% Commuter",
            metric == "weekend_idx"  ~ "% Weekend",
            TRUE ~ metric
        ),
        metric = factor(metric, levels = c("Waktu Tap-in", "Durasi Perjalanan", 
                                           "Trips/Hari", "Hari/Bulan", 
                                           "% Commuter", "% Weekend")),
        cluster = factor(cluster)
    )

# Plot: Faceted rectangle/tile approach (simpler than true radar)
p <- ggplot(radar_long, aes(x = metric, y = value, fill = value)) +
    geom_col(width = 0.6, alpha = 0.75) +
    geom_text(aes(label = sprintf("%.0f", value)), vjust = -0.3, size = 2.5, fontface = "bold") +
    facet_wrap(~ label, ncol = 3) +
    scale_fill_gradient(low = "lightblue", high = "darkblue", name = "Index", limits = c(0, 100)) +
    scale_y_continuous(limits = c(0, 120)) +
    labs(
        title = "Behavioral Profile Index Per Cluster",
        subtitle = "Setiap cluster punya pattern berbeda across 6 dimensi perilaku",
        x = "Behavioral Dimension",
        y = "Index (0-100)"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11, color = "blue"),
        axis.text.x = element_text(angle = 45, hjust = 1, size = 9),
        strip.text = element_text(face = "bold", size = 10),
        panel.border = element_rect(fill = NA, color = "gray80")
    )

png("gmm/visualisasi/plot_behavioral_profile_radar.png", width = 1000, height = 700, res = 120)
print(p)
dev.off()

cat("    ✓ plot_behavioral_profile_radar.png\n")

# Also create a comparison heatmap
radar_matrix <- radar_data %>%
    select(-label) %>%
    column_to_rownames(var = "cluster") %>%
    as.matrix()

library(reshape2)
radar_melted <- melt(radar_matrix)
colnames(radar_melted) <- c("Cluster", "Metric", "Value")

radar_melted <- radar_melted %>%
    mutate(
        Metric = case_when(
            Metric == "tap_idx"      ~ "Waktu\nTap-in",
            Metric == "duration_idx" ~ "Durasi\nPerjalanan",
            Metric == "trips_idx"    ~ "Trips/\nHari",
            Metric == "days_idx"     ~ "Hari/\nBulan",
            Metric == "commuter_idx" ~ "% Commuter",
            Metric == "weekend_idx"  ~ "% Weekend",
            TRUE ~ Metric
        )
    )

p_heat <- ggplot(radar_melted, aes(x = Metric, y = Cluster, fill = Value, label = sprintf("%.0f", Value))) +
    geom_tile(color = "white", size = 2) +
    geom_text(size = 3, fontface = "bold") +
    scale_fill_gradient(low = "white", high = "darkblue", limits = c(0, 100), name = "Index") +
    labs(
        title = "Cluster Behavior Heatmap (5 Clusters × 6 Metrics)",
        subtitle = "Warna lebih gelap = indeks lebih tinggi",
        x = "Behavioral Metric",
        y = "Cluster"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 11),
        axis.text.x = element_text(size = 10),
        axis.text.y = element_text(size = 10)
    )

png("gmm/visualisasi/plot_behavior_heatmap.png", width = 900, height = 500, res = 120)
print(p_heat)
dev.off()

cat("    ✓ plot_behavior_heatmap.png\n\n")

# Summary statistics
cat("    Behavioral Profile Summary:\n")
print(radar_data)
cat("\n")
