# ===================================================================
# DAILY HOURLY BAR CHART - Penumpang Per Jam (1 Hari Tertentu)
# ===================================================================
# Output: daily_hourly.png - Bar chart penumpang per jam
# ===================================================================

library(dplyr)
library(readr)
library(lubridate)
library(ggplot2)

# Load cleaned data
data <- read_csv("tj180_cleaned.csv", show_col_types = FALSE)

# Filter untuk tanggal tertentu (misal: 3 April)
target_date <- as.Date("2023-04-20")

hourly_data <- data %>%
    filter(tapInDate == target_date) %>%
    mutate(jam = hour(tapInTime_24h)) %>%
    group_by(jam) %>%
    summarise(
        penumpang = n(),
        revenue = sum(payAmount, na.rm = TRUE),
        .groups = "drop"
    )

# Create bar chart
p <- ggplot(hourly_data, aes(x = factor(jam), y = penumpang)) +
    geom_col(fill = "#2E86AB", alpha = 0.8) +
    geom_text(aes(label = penumpang), vjust = -0.5, size = 3.5) +
    labs(
        title = paste("Detail Penumpang Per Jam -", format(target_date, "%d %B %Y")),
        x = "Jam",
        y = "Jumlah Penumpang"
    ) +
    theme_minimal() +
    theme(
        plot.title = element_text(face = "bold", size = 14, hjust = 0.5),
        axis.text.x = element_text(angle = 45, hjust = 1),
        panel.grid.minor = element_blank()
    )

# Save PNG
png("visualisasi/daily_hourly.png", width = 1200, height = 600, res = 100)
print(p)
dev.off()

cat("\n=== DAILY HOURLY BAR CHART ===\n")
cat("Tanggal:", format(target_date, "%d %B %Y"), "\n")
cat("Total penumpang:", sum(hourly_data$penumpang), "\n")
cat("Total revenue: Rp", format(sum(hourly_data$revenue), big.mark = ","), "\n")
cat(
    "Peak jam:", hourly_data$jam[which.max(hourly_data$penumpang)],
    "dengan", max(hourly_data$penumpang), "penumpang\n\n"
)
print(hourly_data)
cat("\n✓ Output: visualisasi/daily_hourly.png\n")
