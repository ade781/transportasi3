# ===================================================================
# ARM ANALYSIS -- Association Rule Mining (FP-Growth)
# ===================================================================
# Target  : Menemukan pola asosiasi antar atribut perjalanan
# Method  : FP-Growth via eclat() + ruleInduction() (arules package)
# Input   : step6.csv (raw features) + gmm_dataset.csv (cluster labels)
#
# Proses:
#   1. Gabungkan data step6 (raw) dengan cluster GMM
#   2. Diskritisasi fitur kontinu menjadi kategorikal
#   3. Konversi ke format transaksi (arules)
#   4. Mining frequent itemsets (eclat/FP-Growth)
#   5. Induksi association rules
#   6. Filter & ranking rules
#   7. Simpan hasil + visualisasi
#
# Output:
#   arm_transactions.rds   -- Objek transaksi (arules)
#   arm_rules.rds          -- Objek rules (arules)
#   arm_rules.csv          -- Rules dalam format tabel
#   arm_summary.txt        -- Ringkasan analisis
#   arm_visualization.pdf  -- Visualisasi rules
# ===================================================================

library(readr)
library(dplyr)
library(arules)
library(arulesViz)
library(ggplot2)

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("ARM ANALYSIS -- ASSOCIATION RULE MINING (FP-GROWTH)\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")

# ===================================================================
# 1. Load & Merge Data
# ===================================================================
cat("[1/7] LOADING & MERGING DATA\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

# Step6 has raw values + identifiers
step6 <- read_csv("data_preparation/csv_outputs/step6.csv", show_col_types = FALSE)
# GMM dataset has cluster assignments
gmm_data <- read_csv("gmm/gmm_dataset.csv", show_col_types = FALSE)

cat(sprintf("  step6      : %d rows x %d cols\n", nrow(step6), ncol(step6)))
cat(sprintf("  gmm_dataset: %d rows x %d cols\n", nrow(gmm_data), ncol(gmm_data)))

# Merge: ambil cluster labels dari GMM (hard assignment), raw values dari step6
# New GMM dataset has soft clustering columns: cluster, max_prob, uncertainty, prob_cluster_1..N
# We use the hard assignment (cluster) column for ARM discretization
stopifnot(nrow(step6) == nrow(gmm_data))

merged <- step6 %>%
    mutate(cluster = gmm_data$cluster)

cat(sprintf("  merged     : %d rows x %d cols\n", nrow(merged), ncol(merged)))
cat(sprintf("  Columns    : %s\n\n", paste(names(merged), collapse = ", ")))

# ===================================================================
# 2. Diskritisasi Fitur (Binning)
# ===================================================================
cat("[2/7] DISKRITISASI FITUR\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

# 2a. Waktu Keberangkatan (tapIn_hour) -> periode waktu
# Berdasarkan pola operasional TransJakarta
merged$waktu_berangkat <- cut(
    merged$tapIn_hour,
    breaks = c(5, 7, 9, 12, 15, 18, 22),
    labels = c(
        "Subuh(05-07)", "PagiRush(07-09)", "Pagi(09-12)",
        "Siang(12-15)", "SoreRush(15-18)", "Malam(18-22)"
    ),
    include.lowest = TRUE, right = FALSE
)

# 2b. Waktu Kedatangan (tapOut_hour) -> periode waktu
merged$waktu_tiba <- cut(
    merged$tapOut_hour,
    breaks = c(5, 7, 9, 12, 15, 18, 22),
    labels = c(
        "TibaSubuh(05-07)", "TibaPagiRush(07-09)", "TibaPagi(09-12)",
        "TibaSiang(12-15)", "TibaSoreRush(15-18)", "TibaMalam(18-22)"
    ),
    include.lowest = TRUE, right = FALSE
)

# 2c. Durasi Perjalanan (duration_minutes) -> kategori durasi
merged$kategori_durasi <- cut(
    merged$duration_minutes,
    breaks = c(0, 30, 60, 90, 120, 180),
    labels = c(
        "Singkat(<30m)", "Sedang(30-60m)", "Normal(60-90m)",
        "Lama(90-120m)", "SangatLama(>120m)"
    ),
    include.lowest = TRUE, right = TRUE
)

# 2d. Hari dalam seminggu (dari tapInDate)
merged$tapInDate <- as.Date(merged$tapInDate)
day_num <- as.integer(format(merged$tapInDate, "%u")) # 1=Monday, 7=Sunday
merged$tipe_hari <- ifelse(day_num <= 5, "Weekday", "Weekend")

# 2e. Cluster GMM -> label
merged$segmen_gmm <- paste0("Cluster_", merged$cluster)

cat("  Binning waktu_berangkat:\n")
print(table(merged$waktu_berangkat))
cat("\n  Binning waktu_tiba:\n")
print(table(merged$waktu_tiba))
cat("\n  Binning kategori_durasi:\n")
print(table(merged$kategori_durasi))
cat("\n  Tipe hari:\n")
print(table(merged$tipe_hari))
cat("\n  Segmen GMM:\n")
print(table(merged$segmen_gmm))
cat("\n")

# Check for NAs from binning
na_check <- sapply(merged[, c(
    "waktu_berangkat", "waktu_tiba",
    "kategori_durasi", "tipe_hari",
    "segmen_gmm"
)], function(x) sum(is.na(x)))
cat("  NA check setelah binning:\n")
print(na_check)
cat("\n")

# Remove rows with NA (edge cases from binning)
arm_cols <- c(
    "waktu_berangkat", "waktu_tiba", "kategori_durasi",
    "tipe_hari", "segmen_gmm"
)
merged_clean <- merged %>%
    filter(complete.cases(across(all_of(arm_cols))))

cat(sprintf(
    "  Records setelah clean: %d (dropped %d)\n\n",
    nrow(merged_clean), nrow(merged) - nrow(merged_clean)
))

# ===================================================================
# 3. Konversi ke Transaksi (arules)
# ===================================================================
cat("[3/7] KONVERSI KE FORMAT TRANSAKSI\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

# Select only discretized columns
trans_df <- merged_clean %>%
    select(all_of(arm_cols)) %>%
    mutate(across(everything(), as.factor))

# Convert to transactions
transactions <- as(trans_df, "transactions")

cat(sprintf("  Transactions: %d\n", length(transactions)))
cat(sprintf("  Items       : %d\n", ncol(transactions)))
cat("\n  Item labels:\n")
item_labels <- itemLabels(transactions)
for (il in item_labels) {
    cat(sprintf("    %s\n", il))
}
cat("\n")

# Item frequency
cat("  Item frequency (top 15):\n")
item_freq <- itemFrequency(transactions, type = "absolute")
item_freq_sorted <- sort(item_freq, decreasing = TRUE)
for (i in seq_len(min(15, length(item_freq_sorted)))) {
    nm <- names(item_freq_sorted)[i]
    cnt <- item_freq_sorted[i]
    pct <- cnt / length(transactions) * 100
    cat(sprintf("    %-30s: %7d (%.1f%%)\n", nm, cnt, pct))
}
cat("\n")

# Save transactions
saveRDS(transactions, "arm/arm_transactions.rds")
cat("  Saved: arm/arm_transactions.rds\n\n")

# ===================================================================
# 4. Mining Frequent Itemsets (eclat -- FP-Growth equivalent)
# ===================================================================
cat("[4/7] MINING FREQUENT ITEMSETS\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

# eclat is the R implementation closest to FP-Growth
# Both use depth-first search on the itemset lattice
min_support <- 0.02 # 2% minimum support
min_length <- 2 # at least 2 items
max_length <- 4 # max 4 items

cat(sprintf(
    "  min_support: %.2f (%.0f%% = ~%d transactions)\n",
    min_support, min_support * 100,
    round(min_support * length(transactions))
))
cat(sprintf("  min_length : %d\n", min_length))
cat(sprintf("  max_length : %d\n\n", max_length))

freq_itemsets <- eclat(
    transactions,
    parameter = list(
        support = min_support,
        minlen  = min_length,
        maxlen  = max_length
    ),
    control = list(verbose = FALSE)
)

cat(sprintf("  Frequent itemsets found: %d\n", length(freq_itemsets)))
cat("\n  Top 10 frequent itemsets:\n")
top_fi <- sort(freq_itemsets, by = "support", decreasing = TRUE)
top_fi_df <- as(head(top_fi, 10), "data.frame")
print(top_fi_df)
cat("\n")

# ===================================================================
# 5. Induksi Association Rules
# ===================================================================
cat("[5/7] RULE INDUCTION\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

min_confidence <- 0.5 # 50% minimum confidence

cat(sprintf(
    "  min_confidence: %.2f (%.0f%%)\n\n", min_confidence,
    min_confidence * 100
))

rules <- ruleInduction(freq_itemsets, transactions,
    confidence = min_confidence
)

cat(sprintf("  Rules generated: %d\n", length(rules)))

# Remove redundant rules
rules <- rules[!is.redundant(rules)]
cat(sprintf("  Rules after removing redundant: %d\n\n", length(rules)))

# ===================================================================
# 5b. Hitung Lift & Filter
# ===================================================================
rules_df <- as(rules, "data.frame")
rules_df <- rules_df %>%
    arrange(desc(lift), desc(confidence), desc(support))

# Filter: lift > 1 (positively correlated)
rules_positive <- rules[quality(rules)$lift > 1]
cat(sprintf("  Rules with lift > 1: %d\n", length(rules_positive)))

# Summary statistics
cat("\n  Quality metrics summary:\n")
cat(sprintf(
    "    Support    : %.4f -- %.4f\n",
    min(quality(rules)$support), max(quality(rules)$support)
))
cat(sprintf(
    "    Confidence : %.4f -- %.4f\n",
    min(quality(rules)$confidence), max(quality(rules)$confidence)
))
cat(sprintf(
    "    Lift       : %.4f -- %.4f\n\n",
    min(quality(rules)$lift), max(quality(rules)$lift)
))

# Top 20 rules by lift
cat("  Top 20 rules (by lift):\n")
top_rules <- head(sort(rules, by = "lift", decreasing = TRUE), 20)
top_rules_df <- as(top_rules, "data.frame")
for (i in seq_len(nrow(top_rules_df))) {
    cat(sprintf(
        "    %2d. %s\n        sup=%.3f  conf=%.3f  lift=%.3f\n",
        i, top_rules_df$rules[i],
        top_rules_df$support[i],
        top_rules_df$confidence[i],
        top_rules_df$lift[i]
    ))
}
cat("\n")

# ===================================================================
# 6. Save Results
# ===================================================================
cat("[6/7] SAVING RESULTS\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")

# 6a. Save rules object
saveRDS(rules, "arm/arm_rules.rds")
cat("  Saved: arm/arm_rules.rds\n")

# 6b. Save rules as CSV
all_rules_df <- as(sort(rules, by = "lift", decreasing = TRUE), "data.frame")
write_csv(all_rules_df, "arm/arm_rules.csv")
cat(sprintf("  Saved: arm/arm_rules.csv (%d rules)\n", nrow(all_rules_df)))

# 6c. Save discretized dataset
merged_out <- merged_clean %>%
    select(
        transID, corridorID, tapInDate, tapIn_hour, tapOut_hour,
        duration_minutes, cluster, all_of(arm_cols)
    )
write_csv(merged_out, "arm/arm_dataset.csv")
cat(sprintf(
    "  Saved: arm/arm_dataset.csv (%d rows x %d cols)\n",
    nrow(merged_out), ncol(merged_out)
))

# 6d. Text summary
summary_lines <- c(
    "=== ARM ANALYSIS SUMMARY ===",
    sprintf("Date: %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
    sprintf("Method: FP-Growth (eclat + ruleInduction)"),
    sprintf("Transactions: %d", length(transactions)),
    sprintf("Items: %d", ncol(transactions)),
    sprintf("min_support: %.2f", min_support),
    sprintf("min_confidence: %.2f", min_confidence),
    "",
    sprintf("Frequent Itemsets: %d", length(freq_itemsets)),
    sprintf("Total Rules: %d", length(rules)),
    sprintf("Rules with Lift > 1: %d", length(rules_positive)),
    "",
    "--- Discretization Scheme ---",
    "waktu_berangkat: Subuh(05-07), PagiRush(07-09), Pagi(09-12), Siang(12-15), SoreRush(15-18), Malam(18-22)",
    "waktu_tiba: TibaSubuh(05-07), TibaPagiRush(07-09), TibaPagi(09-12), TibaSiang(12-15), TibaSoreRush(15-18), TibaMalam(18-22)",
    "kategori_durasi: Singkat(<30m), Sedang(30-60m), Normal(60-90m), Lama(90-120m), SangatLama(>120m)",
    "tipe_hari: Weekday, Weekend",
    "segmen_gmm: Cluster_1 sampai Cluster_15",
    "",
    "--- Top 20 Rules (by lift) ---",
    ""
)

for (i in seq_len(min(20, nrow(all_rules_df)))) {
    summary_lines <- c(
        summary_lines,
        sprintf("%2d. %s", i, all_rules_df$rules[i]),
        sprintf(
            "    support=%.4f  confidence=%.4f  lift=%.4f",
            all_rules_df$support[i], all_rules_df$confidence[i],
            all_rules_df$lift[i]
        ),
        ""
    )
}

writeLines(summary_lines, "arm/arm_summary.txt")
cat("  Saved: arm/arm_summary.txt\n\n")

# ===================================================================
# 7. Visualization
# ===================================================================
cat("[7/7] GENERATING VISUALIZATION\n")
cat(paste0(rep("-", 70), collapse = ""), "\n")

pdf("arm/arm_visualization.pdf", width = 14, height = 10)

# Page 1: Scatter plot (support vs confidence, colored by lift)
rules_viz_df <- as(rules, "data.frame")

p1 <- ggplot(rules_viz_df, aes(x = support, y = confidence, color = lift)) +
    geom_point(alpha = 0.6, size = 2) +
    scale_color_gradient2(
        low = "#2166AC", mid = "#FFFFBF", high = "#B2182B",
        midpoint = median(rules_viz_df$lift),
        name = "Lift"
    ) +
    geom_hline(
        yintercept = min_confidence, linetype = "dashed",
        color = "gray50"
    ) +
    geom_vline(
        xintercept = min_support, linetype = "dashed",
        color = "gray50"
    ) +
    labs(
        title = "Association Rules: Support vs Confidence",
        subtitle = sprintf(
            "%d rules (min_sup=%.2f, min_conf=%.2f)",
            length(rules), min_support, min_confidence
        ),
        x = "Support", y = "Confidence"
    ) +
    theme_minimal(base_size = 13) +
    theme(plot.title = element_text(size = 16, face = "bold"))
print(p1)

# Page 2: Top 15 rules by lift (horizontal bar)
top15_df <- head(all_rules_df, 15)
top15_df$rules <- factor(top15_df$rules,
    levels = rev(top15_df$rules)
)

p2 <- ggplot(top15_df, aes(x = rules, y = lift, fill = confidence)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    coord_flip() +
    scale_fill_gradient(
        low = "#FEE08B", high = "#D73027",
        name = "Confidence"
    ) +
    labs(
        title = "Top 15 Association Rules (by Lift)",
        subtitle = "Higher lift = stronger association",
        x = "", y = "Lift"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(size = 16, face = "bold"),
        axis.text.y = element_text(size = 8)
    )
print(p2)

# Page 3: Item frequency bar chart
item_freq_df <- data.frame(
    Item = names(item_freq),
    Frequency = as.numeric(item_freq),
    Proportion = as.numeric(item_freq) / length(transactions)
)
item_freq_df <- item_freq_df %>% arrange(desc(Frequency))
item_freq_df$Item <- factor(item_freq_df$Item,
    levels = rev(item_freq_df$Item)
)

p3 <- ggplot(item_freq_df, aes(x = Item, y = Proportion, fill = Proportion)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    coord_flip() +
    scale_fill_gradient(low = "#A6D854", high = "#1B9E77") +
    labs(
        title = "Item Frequency dalam Transaksi",
        subtitle = sprintf(
            "%d transactions, %d items",
            length(transactions), ncol(transactions)
        ),
        x = "", y = "Proportion"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(size = 16, face = "bold"),
        axis.text.y = element_text(size = 7),
        legend.position = "none"
    )
print(p3)

# Page 4: Support vs Lift colored by rule length
rules_viz_df$length <- sapply(strsplit(as.character(rules_viz_df$rules), ","), length)

p4 <- ggplot(rules_viz_df, aes(
    x = support, y = lift,
    color = factor(length)
)) +
    geom_point(alpha = 0.5, size = 2) +
    scale_color_brewer(palette = "Set1", name = "Rule Length") +
    labs(
        title = "Support vs Lift (colored by Rule Length)",
        subtitle = "Longer rules tend to have higher lift but lower support",
        x = "Support", y = "Lift"
    ) +
    theme_minimal(base_size = 13) +
    theme(
        plot.title = element_text(size = 16, face = "bold"),
        legend.position = "bottom"
    )
print(p4)

dev.off()
cat("  Saved: arm/arm_visualization.pdf (4 pages)\n\n")

# ===================================================================
# DONE
# ===================================================================
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("ARM ANALYSIS COMPLETE\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")
cat(sprintf("  Method        : FP-Growth (eclat + ruleInduction)\n"))
cat(sprintf("  Transactions  : %d\n", length(transactions)))
cat(sprintf("  Items         : %d\n", ncol(transactions)))
cat(sprintf("  Freq Itemsets : %d\n", length(freq_itemsets)))
cat(sprintf("  Rules         : %d\n", length(rules)))
cat(sprintf("  Rules lift>1  : %d\n\n", length(rules_positive)))
cat("  Output Files:\n")
cat("    arm/arm_transactions.rds   Objek transaksi\n")
cat("    arm/arm_rules.rds          Objek rules\n")
cat("    arm/arm_rules.csv          Rules (tabel)\n")
cat("    arm/arm_dataset.csv        Dataset diskritisasi\n")
cat("    arm/arm_summary.txt        Ringkasan analisis\n")
cat("    arm/arm_visualization.pdf  Visualisasi\n\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
