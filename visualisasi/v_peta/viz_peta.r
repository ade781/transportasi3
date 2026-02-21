# ===================================================================
# VISUALISASI PETA -- Peta Halte & Rute TransJakarta
# ===================================================================
# Menghasilkan visualisasi geospasial dari data TransJakarta:
# - Peta sebaran halte (tap in & tap out)
# - Peta heatmap kepadatan penumpang
# - Peta cluster GMM di atas halte
# - Peta rute populer (OD pairs)
# - Peta per-waktu (rush hour vs off-peak)
# - Leaflet interactive map (HTML)
#
# Input: tj180.csv (raw, punya lat/lon halte)
#        gmm/gmm_dataset.csv (cluster assignments)
#        data_preparation/csv_outputs/step6.csv (cleaned features)
#
# Output: visualisasi/v_peta/ (PNG + HTML)
# ===================================================================

library(readr)
library(dplyr)
library(ggplot2)
library(sf)
library(leaflet)
library(htmlwidgets)
library(scales)
library(RColorBrewer)
library(tidyr)

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI PETA TRANSJAKARTA\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")

OUT_DIR <- "visualisasi/v_peta"

# ===================================================================
# LOAD DATA
# ===================================================================
cat("[LOAD] Memuat data...\n")

raw <- read_csv("tj180.csv", show_col_types = FALSE)
step6 <- read_csv("data_preparation/csv_outputs/step6.csv", show_col_types = FALSE)
gmm_data <- read_csv("gmm/gmm_dataset.csv", show_col_types = FALSE)

# Gabungkan: ambil lat/lon dari raw, cluster dari GMM
# step6 & gmm_data punya 162,719 rows (setelah cleaning)
# raw punya 189,500 rows -- perlu match via transID

# Identify which raw rows survived cleaning
clean_ids <- step6$transID
raw_clean <- raw %>%
  filter(transID %in% clean_ids) %>%
  # Join with step6 to get row position
  inner_join(
    step6 %>% mutate(row_idx = row_number()) %>%
      rename(s6_tapInDate = tapInDate) %>%
      select(transID, row_idx, tapIn_hour, tapOut_hour, duration_minutes, s6_tapInDate),
    by = "transID"
  )

# Attach cluster info
raw_clean$cluster <- gmm_data$cluster[raw_clean$row_idx]
raw_clean$max_prob <- gmm_data$max_prob[raw_clean$row_idx]
# tapInDate from step6
raw_clean$tapInDate <- as.Date(raw_clean$s6_tapInDate)

cat(sprintf("  Raw data       : %d rows\n", nrow(raw)))
cat(sprintf("  Cleaned+merged : %d rows\n", nrow(raw_clean)))
cat(sprintf("  Lat range      : %.4f to %.4f\n",
            min(raw_clean$tapInStopsLat, na.rm = TRUE),
            max(raw_clean$tapInStopsLat, na.rm = TRUE)))
cat(sprintf("  Lon range      : %.4f to %.4f\n",
            min(raw_clean$tapInStopsLon, na.rm = TRUE),
            max(raw_clean$tapInStopsLon, na.rm = TRUE)))

# Jakarta bounding box (approx)
jkt_lat <- c(-6.40, -6.08)
jkt_lon <- c(106.60, 107.05)

# Unique stops (halte)
stops_in <- raw_clean %>%
  group_by(tapInStops, tapInStopsName, tapInStopsLat, tapInStopsLon) %>%
  summarise(n_trips = n(), .groups = "drop") %>%
  rename(stop_id = tapInStops, stop_name = tapInStopsName,
         lat = tapInStopsLat, lon = tapInStopsLon) %>%
  mutate(type = "Tap In")

stops_out <- raw_clean %>%
  group_by(tapOutStops, tapOutStopsName, tapOutStopsLat, tapOutStopsLon) %>%
  summarise(n_trips = n(), .groups = "drop") %>%
  rename(stop_id = tapOutStops, stop_name = tapOutStopsName,
         lat = tapOutStopsLat, lon = tapOutStopsLon) %>%
  mutate(type = "Tap Out")

# Combined unique stops
all_stops <- bind_rows(stops_in, stops_out) %>%
  group_by(stop_id, stop_name, lat, lon) %>%
  summarise(n_trips = sum(n_trips), .groups = "drop")

cat(sprintf("  Unique halte   : %d\n\n", nrow(all_stops)))

# Color palette for clusters
k <- length(unique(raw_clean$cluster))
if (k <= 12) {
  cluster_cols <- brewer.pal(max(k, 3), "Set3")
} else {
  cluster_cols <- colorRampPalette(brewer.pal(12, "Set3"))(k)
}

# ===================================================================
# 1. PETA SEBARAN HALTE (semua halte TransJakarta)
# ===================================================================
cat("[1/10] Peta Sebaran Halte TransJakarta\n")

p <- ggplot(all_stops, aes(x = lon, y = lat)) +
  geom_point(aes(size = n_trips, color = n_trips), alpha = 0.6) +
  scale_color_gradient(low = "#FEE08B", high = "#D73027",
                       name = "Jumlah\nTrip",
                       labels = comma) +
  scale_size_continuous(range = c(0.5, 5), guide = "none") +
  coord_fixed(ratio = 1.15) +
  labs(title = "Sebaran Halte TransJakarta",
       subtitle = sprintf("%s halte | %s total trips (April 2023)",
                          format(nrow(all_stops), big.mark = ","),
                          format(sum(all_stops$n_trips), big.mark = ",")),
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14),
        panel.grid.minor = element_blank())
ggsave(file.path(OUT_DIR, "01_sebaran_halte.png"), p,
       width = 12, height = 10, dpi = 150)
cat("  Saved: 01_sebaran_halte.png\n")

# ===================================================================
# 2. PETA HALTE TERSIBUK (Top 30 halte)
# ===================================================================
cat("[2/10] Top 30 Halte Tersibuk\n")

top30 <- all_stops %>%
  arrange(desc(n_trips)) %>%
  head(30)

p <- ggplot() +
  geom_point(data = all_stops, aes(x = lon, y = lat),
             color = "gray80", size = 0.5, alpha = 0.5) +
  geom_point(data = top30, aes(x = lon, y = lat, size = n_trips),
             color = "#D73027", alpha = 0.7) +
  geom_text(data = top30 %>% head(15),
            aes(x = lon, y = lat, label = stop_name),
            size = 2.2, nudge_y = 0.003, check_overlap = TRUE,
            fontface = "bold") +
  scale_size_continuous(range = c(2, 10), name = "Trips",
                        labels = comma) +
  coord_fixed(ratio = 1.15) +
  labs(title = "30 Halte Tersibuk TransJakarta",
       subtitle = "Label ditampilkan untuk 15 halte teratas",
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14))
ggsave(file.path(OUT_DIR, "02_halte_tersibuk.png"), p,
       width = 12, height = 10, dpi = 150)
cat("  Saved: 02_halte_tersibuk.png\n")

# ===================================================================
# 3. PETA HEATMAP TAP-IN (Kepadatan Penumpang Naik)
# ===================================================================
cat("[3/10] Heatmap Tap-In\n")

p <- ggplot(raw_clean, aes(x = tapInStopsLon, y = tapInStopsLat)) +
  stat_density_2d(aes(fill = after_stat(density)),
                  geom = "raster", contour = FALSE, n = 200) +
  scale_fill_gradient(low = "white", high = "#D73027",
                      name = "Kepadatan") +
  geom_point(data = top30, aes(x = lon, y = lat),
             color = "black", size = 1, shape = 4) +
  coord_fixed(ratio = 1.15,
              xlim = jkt_lon, ylim = jkt_lat) +
  labs(title = "Heatmap Kepadatan Penumpang Naik (Tap In)",
       subtitle = sprintf("%s transaksi | April 2023",
                          format(nrow(raw_clean), big.mark = ",")),
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14))
ggsave(file.path(OUT_DIR, "03_heatmap_tapin.png"), p,
       width = 12, height = 10, dpi = 150)
cat("  Saved: 03_heatmap_tapin.png\n")

# ===================================================================
# 4. PETA HEATMAP TAP-OUT (Kepadatan Penumpang Turun)
# ===================================================================
cat("[4/10] Heatmap Tap-Out\n")

p <- ggplot(raw_clean, aes(x = tapOutStopsLon, y = tapOutStopsLat)) +
  stat_density_2d(aes(fill = after_stat(density)),
                  geom = "raster", contour = FALSE, n = 200) +
  scale_fill_gradient(low = "white", high = "#2166AC",
                      name = "Kepadatan") +
  geom_point(data = top30, aes(x = lon, y = lat),
             color = "black", size = 1, shape = 4) +
  coord_fixed(ratio = 1.15,
              xlim = jkt_lon, ylim = jkt_lat) +
  labs(title = "Heatmap Kepadatan Penumpang Turun (Tap Out)",
       subtitle = sprintf("%s transaksi | April 2023",
                          format(nrow(raw_clean), big.mark = ",")),
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14))
ggsave(file.path(OUT_DIR, "04_heatmap_tapout.png"), p,
       width = 12, height = 10, dpi = 150)
cat("  Saved: 04_heatmap_tapout.png\n")

# ===================================================================
# 5. PETA CLUSTER GMM -- Halte Tap-In diwarnai per cluster
# ===================================================================
cat("[5/10] Peta Cluster GMM (Tap-In)\n")

# Dominant cluster per tap-in stop
stop_cluster <- raw_clean %>%
  group_by(tapInStops, tapInStopsName, tapInStopsLat, tapInStopsLon) %>%
  summarise(
    n_trips = n(),
    dominant_cluster = as.integer(names(sort(table(cluster), decreasing = TRUE))[1]),
    avg_max_prob = mean(max_prob),
    .groups = "drop"
  )

p <- ggplot(stop_cluster, aes(x = tapInStopsLon, y = tapInStopsLat,
                               color = factor(dominant_cluster),
                               size = n_trips)) +
  geom_point(alpha = 0.6) +
  scale_color_manual(values = cluster_cols, name = "Dominant\nCluster") +
  scale_size_continuous(range = c(0.5, 5), guide = "none") +
  coord_fixed(ratio = 1.15) +
  labs(title = "GMM Cluster per Halte (Tap In)",
       subtitle = "Warna = cluster dominan di halte tersebut",
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14),
        legend.position = "right") +
  guides(color = guide_legend(override.aes = list(size = 4, alpha = 1)))
ggsave(file.path(OUT_DIR, "05_cluster_peta_tapin.png"), p,
       width = 14, height = 10, dpi = 150)
cat("  Saved: 05_cluster_peta_tapin.png\n")

# ===================================================================
# 6. PETA PER WAKTU (Peak vs Off-Peak)
# ===================================================================
cat("[6/10] Peta per Waktu (Rush Hour vs Off-Peak)\n")

# Classify time periods
raw_clean$waktu <- cut(
  raw_clean$tapIn_hour,
  breaks = c(5, 7, 9, 12, 15, 18, 22),
  labels = c("Subuh(05-07)", "Pagi Rush(07-09)", "Pagi(09-12)",
             "Siang(12-15)", "Sore Rush(15-18)", "Malam(18-22)"),
  include.lowest = TRUE, right = FALSE
)

waktu_colors <- c("Subuh(05-07)" = "#1B9E77", "Pagi Rush(07-09)" = "#D95F02",
                   "Pagi(09-12)" = "#7570B3", "Siang(12-15)" = "#E7298A",
                   "Sore Rush(15-18)" = "#E6AB02", "Malam(18-22)" = "#66A61E")

# Faceted map by time period
p <- ggplot(raw_clean %>% filter(!is.na(waktu)),
            aes(x = tapInStopsLon, y = tapInStopsLat)) +
  stat_density_2d(aes(fill = after_stat(density)),
                  geom = "raster", contour = FALSE, n = 120) +
  scale_fill_gradient(low = "white", high = "#D73027",
                      name = "Kepadatan") +
  coord_fixed(ratio = 1.15,
              xlim = jkt_lon, ylim = jkt_lat) +
  facet_wrap(~waktu, ncol = 3) +
  labs(title = "Kepadatan Penumpang per Periode Waktu",
       subtitle = "Heatmap tap-in di setiap slot waktu operasional",
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 10) +
  theme(plot.title = element_text(face = "bold", size = 14),
        strip.text = element_text(face = "bold", size = 11))
ggsave(file.path(OUT_DIR, "06_peta_per_waktu.png"), p,
       width = 16, height = 10, dpi = 150)
cat("  Saved: 06_peta_per_waktu.png\n")

# ===================================================================
# 7. TOP ORIGIN-DESTINATION PAIRS (Rute Populer)
# ===================================================================
cat("[7/10] Top OD Pairs (Rute Populer)\n")

od_pairs <- raw_clean %>%
  group_by(tapInStops, tapInStopsName, tapInStopsLat, tapInStopsLon,
           tapOutStops, tapOutStopsName, tapOutStopsLat, tapOutStopsLon) %>%
  summarise(n_trips = n(), .groups = "drop") %>%
  arrange(desc(n_trips))

top_od <- head(od_pairs, 20)

cat("  Top 10 Origin-Destination:\n")
for (i in 1:10) {
  cat(sprintf("    %2d. %s -> %s (%d trips)\n",
              i, top_od$tapInStopsName[i], top_od$tapOutStopsName[i],
              top_od$n_trips[i]))
}

# Plot top 20 OD as lines on map
p <- ggplot() +
  geom_point(data = all_stops, aes(x = lon, y = lat),
             color = "gray85", size = 0.3, alpha = 0.3) +
  geom_segment(data = top_od,
               aes(x = tapInStopsLon, y = tapInStopsLat,
                   xend = tapOutStopsLon, yend = tapOutStopsLat,
                   linewidth = n_trips, alpha = n_trips),
               color = "#D73027") +
  geom_point(data = top_od,
             aes(x = tapInStopsLon, y = tapInStopsLat),
             color = "#377EB8", size = 3, shape = 16) +
  geom_point(data = top_od,
             aes(x = tapOutStopsLon, y = tapOutStopsLat),
             color = "#4DAF4A", size = 3, shape = 17) +
  scale_linewidth_continuous(range = c(0.3, 3), guide = "none") +
  scale_alpha_continuous(range = c(0.3, 0.8), guide = "none") +
  coord_fixed(ratio = 1.15) +
  labs(title = "20 Rute Paling Populer (Origin -> Destination)",
       subtitle = "Biru = Origin (Tap In) | Hijau = Destination (Tap Out)",
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14))
ggsave(file.path(OUT_DIR, "07_rute_populer.png"), p,
       width = 12, height = 10, dpi = 150)
cat("  Saved: 07_rute_populer.png\n")

# ===================================================================
# 8. PETA KORIDOR (corridorID)
# ===================================================================
cat("[8/10] Peta Top 10 Koridor\n")

# Top 10 corridors by trip count
top_corridors <- raw_clean %>%
  dplyr::count(corridorID, sort = TRUE) %>%
  head(10)

corridor_data <- raw_clean %>%
  filter(corridorID %in% top_corridors$corridorID) %>%
  mutate(corridorID = factor(corridorID,
                            levels = top_corridors$corridorID))

corr_colors <- brewer.pal(10, "Paired")

p <- ggplot() +
  geom_point(data = all_stops, aes(x = lon, y = lat),
             color = "gray90", size = 0.2, alpha = 0.3) +
  geom_point(data = corridor_data,
             aes(x = tapInStopsLon, y = tapInStopsLat,
                 color = corridorID),
             alpha = 0.4, size = 0.5) +
  scale_color_manual(values = corr_colors, name = "Corridor") +
  coord_fixed(ratio = 1.15) +
  labs(title = "Top 10 Koridor TransJakarta",
       subtitle = "Sebaran halte tap-in per koridor terpadat",
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14),
        legend.position = "right")
ggsave(file.path(OUT_DIR, "08_top_koridor.png"), p,
       width = 14, height = 10, dpi = 150)
cat("  Saved: 08_top_koridor.png\n")

# ===================================================================
# 9. PERBANDINGAN WEEKDAY vs WEEKEND
# ===================================================================
cat("[9/10] Weekday vs Weekend\n")

raw_clean$tipe_hari <- ifelse(
  as.integer(format(as.Date(raw_clean$tapInDate), "%u")) <= 5,
  "Weekday", "Weekend"
)

p <- ggplot(raw_clean, aes(x = tapInStopsLon, y = tapInStopsLat)) +
  stat_density_2d(aes(fill = after_stat(density)),
                  geom = "raster", contour = FALSE, n = 150) +
  scale_fill_gradient(low = "white", high = "#7B3294",
                      name = "Kepadatan") +
  coord_fixed(ratio = 1.15,
              xlim = jkt_lon, ylim = jkt_lat) +
  facet_wrap(~tipe_hari) +
  labs(title = "Kepadatan Penumpang: Weekday vs Weekend",
       subtitle = "Heatmap tap-in per tipe hari",
       x = "Longitude", y = "Latitude") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 14),
        strip.text = element_text(face = "bold", size = 13))
ggsave(file.path(OUT_DIR, "09_weekday_weekend.png"), p,
       width = 14, height = 7, dpi = 150)
cat("  Saved: 09_weekday_weekend.png\n")

# ===================================================================
# 10. INTERACTIVE LEAFLET MAP (HTML)
# ===================================================================
cat("[10/10] Interactive Leaflet Map\n")

# Leaflet: halte diwarnai berdasarkan jumlah trip
pal_trips <- colorNumeric(
  palette = c("#FEE08B", "#FC8D59", "#D73027"),
  domain = all_stops$n_trips
)

# Cluster palette for stop-level
pal_cluster <- colorFactor(
  palette = cluster_cols,
  domain = factor(1:k)
)

# Map 1: Trip volume per halte
m1 <- leaflet(all_stops) %>%
  addProviderTiles(providers$CartoDB.Positron) %>%
  setView(lng = 106.845, lat = -6.215, zoom = 11) %>%
  addCircleMarkers(
    ~lon, ~lat,
    radius = ~pmin(sqrt(n_trips) / 3, 15),
    color = ~pal_trips(n_trips),
    fillOpacity = 0.7,
    stroke = FALSE,
    popup = ~paste0(
      "<b>", stop_name, "</b><br>",
      "ID: ", stop_id, "<br>",
      "Total trips: ", format(n_trips, big.mark = ",")
    )
  ) %>%
  addLegend("bottomright",
            pal = pal_trips,
            values = ~n_trips,
            title = "Jumlah Trip",
            opacity = 0.8)

saveWidget(m1, file.path(OUT_DIR, "10_leaflet_halte_trips.html"),
           selfcontained = FALSE)
cat("  Saved: 10_leaflet_halte_trips.html\n")

# Map 2: Halte per cluster
m2 <- leaflet(stop_cluster) %>%
  addProviderTiles(providers$CartoDB.DarkMatter) %>%
  setView(lng = 106.845, lat = -6.215, zoom = 11) %>%
  addCircleMarkers(
    ~tapInStopsLon, ~tapInStopsLat,
    radius = ~pmin(sqrt(n_trips) / 4, 12),
    color = ~pal_cluster(factor(dominant_cluster)),
    fillOpacity = 0.7,
    stroke = FALSE,
    popup = ~paste0(
      "<b>", tapInStopsName, "</b><br>",
      "Cluster: ", dominant_cluster, "<br>",
      "Avg confidence: ", round(avg_max_prob * 100, 1), "%<br>",
      "Trips: ", format(n_trips, big.mark = ",")
    )
  ) %>%
  addLegend("bottomright",
            pal = pal_cluster,
            values = factor(1:k),
            title = "GMM Cluster",
            opacity = 0.8)

saveWidget(m2, file.path(OUT_DIR, "10_leaflet_halte_cluster.html"),
           selfcontained = FALSE)
cat("  Saved: 10_leaflet_halte_cluster.html\n")

# Map 3: Top OD Routes
m3 <- leaflet() %>%
  addProviderTiles(providers$CartoDB.Positron) %>%
  setView(lng = 106.845, lat = -6.215, zoom = 11) %>%
  addCircleMarkers(
    data = all_stops,
    ~lon, ~lat,
    radius = 2, color = "gray", fillOpacity = 0.3, stroke = FALSE
  )

for (i in 1:nrow(top_od)) {
  route <- top_od[i, ]
  m3 <- m3 %>%
    addPolylines(
      lat = c(route$tapInStopsLat, route$tapOutStopsLat),
      lng = c(route$tapInStopsLon, route$tapOutStopsLon),
      color = "#D73027",
      weight = max(1, route$n_trips / max(top_od$n_trips) * 8),
      opacity = 0.6,
      popup = paste0(
        "<b>Rute #", i, "</b><br>",
        route$tapInStopsName, " -> ", route$tapOutStopsName, "<br>",
        "Trips: ", format(route$n_trips, big.mark = ",")
      )
    )
}

m3 <- m3 %>%
  addCircleMarkers(
    data = top_od,
    ~tapInStopsLon, ~tapInStopsLat,
    radius = 5, color = "#377EB8", fillOpacity = 0.9,
    stroke = TRUE, weight = 1
  ) %>%
  addCircleMarkers(
    data = top_od,
    ~tapOutStopsLon, ~tapOutStopsLat,
    radius = 5, color = "#4DAF4A", fillOpacity = 0.9,
    stroke = TRUE, weight = 1
  )

saveWidget(m3, file.path(OUT_DIR, "10_leaflet_rute_populer.html"),
           selfcontained = FALSE)
cat("  Saved: 10_leaflet_rute_populer.html\n")

# Save top halte & OD data for reference
write_csv(all_stops %>% arrange(desc(n_trips)) %>% head(50),
          file.path(OUT_DIR, "ref_top50_halte.csv"))
write_csv(top_od, file.path(OUT_DIR, "ref_top20_od_pairs.csv"))
cat("  Saved: ref_top50_halte.csv\n")
cat("  Saved: ref_top20_od_pairs.csv\n")

# Summary
cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI PETA SELESAI\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat(sprintf("  Output directory: %s/\n", OUT_DIR))
cat(sprintf("  Total files: %d\n", length(list.files(OUT_DIR))))
cat("  PNG files: peta statis (ggplot2)\n")
cat("  HTML files: peta interaktif (leaflet) -- buka di browser\n\n")
