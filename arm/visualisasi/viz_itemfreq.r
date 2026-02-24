# ===================================================================
# VISUALISASI ARM — FREKUENSI ITEM
# ===================================================================
# Tujuan : Menampilkan top 20 rute TransJakarta yang paling sering
#          muncul dalam transaksi (item frequency).
# Input  : arm/hasil/item_frequency.csv
# Output : arm/visualisasi/plot_item_frequency.png
# ===================================================================

library(ggplot2, warn.conflicts = FALSE)
library(readr,   warn.conflicts = FALSE)
library(dplyr,   warn.conflicts = FALSE)

cat("[viz_itemfreq] Membuat plot frekuensi item...\n")

item_freq <- read_csv("arm/hasil/item_frequency.csv",
                      show_col_types = FALSE) %>%
    head(20) %>%
    mutate(corridorName = factor(corridorName,
                                  levels = rev(corridorName)))

p <- ggplot(item_freq, aes(x = corridorName, y = support * 100)) +
    geom_col(fill = "#2C7BB6", alpha = 0.85) +
    geom_text(aes(label = paste0(round(support * 100, 1), "%")),
              hjust = -0.1, size = 3.2) +
    coord_flip() +
    scale_y_continuous(
        limits = c(0, max(item_freq$support) * 100 * 1.2),
        labels = function(x) paste0(x, "%")
    ) +
    labs(
        title    = "Top 20 Rute Paling Sering dalam Transaksi",
        subtitle = "Item frequency (% dari total transaksi)",
        x        = NULL,
        y        = "Support (%)"
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title    = element_text(face = "bold"),
        plot.subtitle = element_text(color = "gray40"),
        panel.grid.major.y = element_blank(),
        panel.grid.minor   = element_blank()
    )

ggsave("arm/visualisasi/plot_item_frequency.png",
       plot = p, width = 11, height = 7, dpi = 150)
cat("[viz_itemfreq] Tersimpan: arm/visualisasi/plot_item_frequency.png\n")
