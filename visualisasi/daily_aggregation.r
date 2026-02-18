# ===================================================================
# DAILY DETAIL VISUALIZATION - Penumpang Per Jam (1 Hari Tertentu)
# ===================================================================
# Output: daily_detail.png - Plot penumpang per jam kategori
# ===================================================================

library(dplyr)
library(readr)
library(lubridate)
library(ggplot2)

# Load cleaned data
data <- read_csv("tj180_cleaned.csv", show_col_types = FALSE)

# Filter untuk tanggal tertentu (misal: 3 April)
target_date <- as.Date("2023-04-16")

period_data <- data %>%
    filter(tapInDate == target_date) %>%
    group_by(hour_category) %>%
    summarise(
        penumpang = n(),
        revenue = sum(payAmount, na.rm = TRUE),
        .groups = "drop"
    ) %>%
    mutate(
        persen = round((penumpang / sum(penumpang)) * 100, 1),
        label = paste0(hour_category, "\n", penumpang, " (", persen, "%)")
    )

# Create pie chart
p <- ggplot(period_data, aes(x = "", y = penumpang, fill = hour_category)) +
    geom_bar(stat = "identity", width = 1) +
    coord_polar("y", start = 0) +
    scale_fill_manual(
        values = c(
            "Pagi" = "#FF6B6B", "Siang" = "#FFA500",
            "Sore" = "#4ECDC4", "Malam" = "#45B7D1"
        ),
        name = "Periode"
    ) +
    geom_text(aes(label = label),
        position = position_stack(vjust = 0.5),
        size = 4, fontface = "bold"
    ) +
    labs(title = paste(
        "Distribusi Penumpang Berdasarkan Periode -",
        format(target_date, "%d %B %Y")
    )) +
    theme_void() +
    theme(
        plot.title = element_text(face = "bold", size = 14, hjust = 0.5, margin = margin(b = 20)),
        legend.position = "bottom"
    )

# Save PNG
png("visualisasi/daily_detail.png", width = 1000, height = 600, res = 100)
print(p)
dev.off()

cat("\n=== DAILY DETAIL - PIE CHART ===\n")
cat("Tanggal:", format(target_date, "%d %B %Y"), "\n")
cat("Total penumpang:", sum(period_data$penumpang), "\n")
cat("Total revenue: Rp", format(sum(period_data$revenue), big.mark = ","), "\n\n")
print(period_data[, c("hour_category", "penumpang", "persen")])
cat("\n✓ Output: visualisasi/daily_detail.png\n")
