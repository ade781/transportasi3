# ===================================================================
# VISUALISASI DATA PREPARATION
# ===================================================================
# Menghasilkan visualisasi lengkap dari seluruh tahap data preparation
# mulai dari data mentah (tj180.csv) sampai dataset final (tj180_final.csv)
#
# Output: visualisasi/v_data_prep/ (semua PNG)
# ===================================================================

library(readr)
library(dplyr)
library(ggplot2)
library(gridExtra)
library(tidyr)
library(scales)

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI DATA PREPARATION\n")
cat(paste0(rep("=", 70), collapse = ""), "\n\n")

OUT_DIR <- "visualisasi/v_data_prep"

# ===================================================================
# 1. DATA MENTAH (tj180.csv)
# ===================================================================
cat("[1/8] Data Mentah (tj180.csv)\n")
raw <- read_csv("tj180.csv", show_col_types = FALSE)

cat("  Head data mentah:\n")
print(head(raw, 5))
cat(sprintf("\n  Dimensi: %d rows x %d cols\n\n", nrow(raw), ncol(raw)))

# 1a. Missing values heatmap
na_counts <- sapply(raw, function(x) sum(is.na(x)))
na_df <- data.frame(
    Column = names(na_counts),
    NA_Count = as.numeric(na_counts),
    NA_Pct = as.numeric(na_counts) / nrow(raw) * 100
)
na_df <- na_df %>% arrange(desc(NA_Count))
na_df$Column <- factor(na_df$Column, levels = rev(na_df$Column))

p <- ggplot(na_df, aes(x = Column, y = NA_Pct, fill = NA_Pct)) +
    geom_bar(stat = "identity") +
    coord_flip() +
    scale_fill_gradient(low = "#A6D854", high = "#E41A1C") +
    labs(
        title = "Missing Values per Kolom (Data Mentah)",
        subtitle = sprintf(
            "tj180.csv: %s rows x %d cols",
            format(nrow(raw), big.mark = ","), ncol(raw)
        ),
        x = "", y = "% Missing"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none"
    )
ggsave(file.path(OUT_DIR, "01_raw_missing_values.png"), p,
    width = 10, height = 8, dpi = 150
)
cat("  Saved: 01_raw_missing_values.png\n")

# 1b. Raw column types summary
col_types <- sapply(raw, class)
type_df <- data.frame(
    Column = names(col_types),
    Type = sapply(col_types, paste, collapse = "/")
)
write_csv(type_df, file.path(OUT_DIR, "01_raw_column_types.csv"))
cat("  Saved: 01_raw_column_types.csv\n")

# 1c. Distribusi payAmount
p <- ggplot(raw, aes(x = payAmount)) +
    geom_histogram(bins = 50, fill = "#377EB8", alpha = 0.7) +
    labs(
        title = "Distribusi payAmount (Data Mentah)",
        subtitle = sprintf("N = %s", format(nrow(raw), big.mark = ",")),
        x = "payAmount", y = "Frequency"
    ) +
    theme_minimal(base_size = 12) +
    theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_DIR, "01_raw_payamount_dist.png"), p,
    width = 8, height = 5, dpi = 150
)
cat("  Saved: 01_raw_payamount_dist.png\n")

# 1d. Top 10 Corridors
top_corr <- raw %>%
    count(corridorID, sort = TRUE) %>%
    head(10)
top_corr$corridorID <- factor(top_corr$corridorID,
    levels = rev(top_corr$corridorID)
)

p <- ggplot(top_corr, aes(x = corridorID, y = n, fill = n)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    coord_flip() +
    scale_fill_gradient(low = "#FEE08B", high = "#D73027") +
    labs(
        title = "Top 10 Corridor ID (Data Mentah)",
        x = "corridorID", y = "Jumlah Transaksi"
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none"
    )
ggsave(file.path(OUT_DIR, "01_raw_top_corridors.png"), p,
    width = 8, height = 5, dpi = 150
)
cat("  Saved: 01_raw_top_corridors.png\n\n")

# ===================================================================
# 2. STEP 1 - Format Datetime
# ===================================================================
cat("[2/8] Step 1 - Format Datetime\n")
s1 <- read_csv("data_preparation/csv_outputs/step1.csv", show_col_types = FALSE)
cat(sprintf("  Dimensi: %d x %d\n", nrow(s1), ncol(s1)))
cat("  Head:\n")
print(head(s1[, c(
    "transID", "tapInDate", "tapInTime_24h",
    "tapOutDate", "tapOutTime_24h"
)], 5))
cat("\n")

# Save head as CSV for reference
write_csv(head(s1, 10), file.path(OUT_DIR, "02_step1_head.csv"))
cat("  Saved: 02_step1_head.csv\n\n")

# ===================================================================
# 3. STEP 2 - Impute Missing
# ===================================================================
cat("[3/8] Step 2 - Impute Missing\n")
s2 <- read_csv("data_preparation/csv_outputs/step2.csv", show_col_types = FALSE)

# Compare NA before vs after
na_before <- sapply(s1, function(x) sum(is.na(x)))
na_after <- sapply(s2, function(x) sum(is.na(x)))

compare_df <- data.frame(
    Column = names(na_before),
    Before = as.numeric(na_before),
    After = as.numeric(na_after[names(na_before)])
)
compare_df <- compare_df %>%
    filter(Before > 0) %>%
    pivot_longer(cols = c(Before, After), names_to = "Stage", values_to = "NA_Count")

if (nrow(compare_df) > 0) {
    p <- ggplot(compare_df, aes(x = Column, y = NA_Count, fill = Stage)) +
        geom_bar(stat = "identity", position = "dodge", alpha = 0.8) +
        scale_fill_manual(values = c("Before" = "#E41A1C", "After" = "#4DAF4A")) +
        labs(
            title = "Missing Values: Before vs After Imputation (Step 2)",
            x = "Column", y = "NA Count"
        ) +
        theme_minimal(base_size = 11) +
        theme(
            plot.title = element_text(face = "bold"),
            axis.text.x = element_text(angle = 45, hjust = 1)
        )
    ggsave(file.path(OUT_DIR, "03_step2_imputation.png"), p,
        width = 10, height = 6, dpi = 150
    )
    cat("  Saved: 03_step2_imputation.png\n")
}
cat(sprintf("  NA before: %d | after: %d\n\n", sum(na_before), sum(na_after)))

# ===================================================================
# 4. STEP 3 - Drop Incomplete
# ===================================================================
cat("[4/8] Step 3 - Drop Incomplete\n")
s3 <- read_csv("data_preparation/csv_outputs/step3.csv", show_col_types = FALSE)

retention_df <- data.frame(
    Stage = c("Raw", "Step1", "Step2", "Step3"),
    Rows = c(nrow(raw), nrow(s1), nrow(s2), nrow(s3)),
    stringsAsFactors = FALSE
)
retention_df$Stage <- factor(retention_df$Stage, levels = retention_df$Stage)
retention_df$Pct <- retention_df$Rows / nrow(raw) * 100

p <- ggplot(retention_df, aes(x = Stage, y = Rows, fill = Pct)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    geom_text(
        aes(label = sprintf(
            "%s\n(%.1f%%)",
            format(Rows, big.mark = ","), Pct
        )),
        vjust = -0.3, size = 3.5
    ) +
    scale_fill_gradient(low = "#FEE08B", high = "#4DAF4A") +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.15))) +
    labs(
        title = "Data Retention: Langkah 1-3",
        subtitle = sprintf(
            "Dropped %s records (%.1f%%) di Step 3",
            format(nrow(s2) - nrow(s3), big.mark = ","),
            (nrow(s2) - nrow(s3)) / nrow(raw) * 100
        ),
        x = "Pipeline Stage", y = "Jumlah Records"
    ) +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold"),
        legend.position = "none"
    )
ggsave(file.path(OUT_DIR, "04_step3_retention.png"), p,
    width = 8, height = 5, dpi = 150
)
cat("  Saved: 04_step3_retention.png\n\n")

# ===================================================================
# 5. STEP 4 - Temporal Features (Select Key Columns)
# ===================================================================
cat("[5/8] Step 4 - Temporal Features\n")
s4 <- read_csv("data_preparation/csv_outputs/step4.csv", show_col_types = FALSE)
cat(sprintf("  Kolom: %s\n", paste(names(s4), collapse = ", ")))
cat(sprintf("  Dimensi: %d x %d\n", nrow(s4), ncol(s4)))
cat("  Head:\n")
print(head(s4, 5))

write_csv(head(s4, 10), file.path(OUT_DIR, "05_step4_head.csv"))
cat("  Saved: 05_step4_head.csv\n\n")

# ===================================================================
# 6. STEP 5 - Decimal Hour + Operating Hours Filter
# ===================================================================
cat("[6/8] Step 5 - Decimal Hour + Filter\n")
s5 <- read_csv("data_preparation/csv_outputs/step5.csv", show_col_types = FALSE)

# Distribution of tapIn_hour and tapOut_hour
p1 <- ggplot(s5, aes(x = tapIn_hour)) +
    geom_histogram(bins = 50, fill = "#377EB8", alpha = 0.7) +
    labs(
        title = "Distribusi tapIn_hour (Jam Keberangkatan)",
        subtitle = sprintf(
            "N = %s | Range: %.1f - %.1f",
            format(nrow(s5), big.mark = ","),
            min(s5$tapIn_hour), max(s5$tapIn_hour)
        ),
        x = "Jam (desimal)", y = "Frequency"
    ) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold"))

p2 <- ggplot(s5, aes(x = tapOut_hour)) +
    geom_histogram(bins = 50, fill = "#E41A1C", alpha = 0.7) +
    labs(
        title = "Distribusi tapOut_hour (Jam Kedatangan)",
        subtitle = sprintf(
            "N = %s | Range: %.1f - %.1f",
            format(nrow(s5), big.mark = ","),
            min(s5$tapOut_hour), max(s5$tapOut_hour)
        ),
        x = "Jam (desimal)", y = "Frequency"
    ) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold"))

combined <- arrangeGrob(p1, p2, ncol = 2)
ggsave(file.path(OUT_DIR, "06_step5_hour_distributions.png"), combined,
    width = 14, height = 5, dpi = 150
)
cat("  Saved: 06_step5_hour_distributions.png\n")

# Retention: step4 vs step5 (filter operating hours)
cat(sprintf(
    "  Filtered: %d -> %d (removed %d outside 05:00-22:00)\n\n",
    nrow(s4), nrow(s5), nrow(s4) - nrow(s5)
))

# ===================================================================
# 7. STEP 6 - Duration Calculation + Outlier Filter
# ===================================================================
cat("[7/8] Step 6 - Duration Calculation\n")
s6 <- read_csv("data_preparation/csv_outputs/step6.csv", show_col_types = FALSE)

# Duration distribution
p <- ggplot(s6, aes(x = duration_minutes)) +
    geom_histogram(bins = 60, fill = "#4DAF4A", alpha = 0.7) +
    geom_vline(
        xintercept = mean(s6$duration_minutes), color = "red",
        linetype = "dashed", linewidth = 0.8
    ) +
    annotate("text",
        x = mean(s6$duration_minutes) + 5,
        y = Inf, vjust = 2,
        label = sprintf("Mean = %.1f min", mean(s6$duration_minutes)),
        color = "red", size = 4
    ) +
    labs(
        title = "Distribusi Durasi Perjalanan (Step 6)",
        subtitle = sprintf(
            "N = %s | Range: %.0f - %.0f min | SD = %.1f min",
            format(nrow(s6), big.mark = ","),
            min(s6$duration_minutes), max(s6$duration_minutes),
            sd(s6$duration_minutes)
        ),
        x = "Duration (menit)", y = "Frequency"
    ) +
    theme_minimal(base_size = 12) +
    theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_DIR, "07_step6_duration_dist.png"), p,
    width = 9, height = 5, dpi = 150
)
cat("  Saved: 07_step6_duration_dist.png\n")

# Scatter: tapIn vs tapOut, colored by duration
set.seed(42)
sample_idx <- sample(nrow(s6), min(20000, nrow(s6)))
s6_sample <- s6[sample_idx, ]

p <- ggplot(s6_sample, aes(
    x = tapIn_hour, y = tapOut_hour,
    color = duration_minutes
)) +
    geom_point(alpha = 0.3, size = 0.8) +
    scale_color_gradient2(
        low = "#2166AC", mid = "#FFFFBF", high = "#B2182B",
        midpoint = median(s6$duration_minutes),
        name = "Duration\n(min)"
    ) +
    labs(
        title = "tapIn vs tapOut (colored by duration)",
        subtitle = sprintf(
            "Sample of %s points",
            format(length(sample_idx), big.mark = ",")
        ),
        x = "tapIn_hour", y = "tapOut_hour"
    ) +
    theme_minimal(base_size = 12) +
    theme(plot.title = element_text(face = "bold"))
ggsave(file.path(OUT_DIR, "07_step6_scatter_in_out.png"), p,
    width = 9, height = 7, dpi = 150
)
cat("  Saved: 07_step6_scatter_in_out.png\n")

# Summary statistics
cat("  Head step6:\n")
print(head(s6, 5))
write_csv(head(s6, 10), file.path(OUT_DIR, "07_step6_head.csv"))
cat("  Saved: 07_step6_head.csv\n\n")

# ===================================================================
# 8. STEP 7 - Z-Score Normalization (Final)
# ===================================================================
cat("[8/8] Step 7 - Z-Score Normalization (Final)\n")
s7 <- read_csv("tj180_final.csv", show_col_types = FALSE)

# Distribution of Z-scored features
plots <- list()
colors <- c("#377EB8", "#E41A1C", "#4DAF4A")
for (i in seq_along(names(s7))) {
    col <- names(s7)[i]
    plots[[i]] <- ggplot(s7, aes(x = .data[[col]])) +
        geom_histogram(bins = 50, fill = colors[i], alpha = 0.7) +
        geom_vline(xintercept = 0, color = "black", linetype = "dashed") +
        labs(
            title = sprintf("%s (Z-scored)", col),
            subtitle = sprintf(
                "mean=%.4f, sd=%.4f",
                mean(s7[[col]]), sd(s7[[col]])
            ),
            x = "Z-score", y = "Freq"
        ) +
        theme_minimal(base_size = 10) +
        theme(plot.title = element_text(face = "bold", size = 11))
}

combined <- arrangeGrob(grobs = plots, ncol = 3)
ggsave(file.path(OUT_DIR, "08_step7_zscore_distributions.png"), combined,
    width = 15, height = 5, dpi = 150
)
cat("  Saved: 08_step7_zscore_distributions.png\n")

# Pairwise scatter (Z-scored)
set.seed(42)
s7_sample <- s7[sample(nrow(s7), min(20000, nrow(s7))), ]

p1 <- ggplot(s7_sample, aes(x = tapIn_hour, y = tapOut_hour)) +
    geom_point(alpha = 0.2, size = 0.5, color = "#377EB8") +
    labs(
        title = "tapIn vs tapOut (Z-scored)",
        x = "tapIn_hour (Z)", y = "tapOut_hour (Z)"
    ) +
    theme_minimal(base_size = 10)

p2 <- ggplot(s7_sample, aes(x = tapIn_hour, y = duration_minutes)) +
    geom_point(alpha = 0.2, size = 0.5, color = "#E41A1C") +
    labs(
        title = "tapIn vs Duration (Z-scored)",
        x = "tapIn_hour (Z)", y = "duration_minutes (Z)"
    ) +
    theme_minimal(base_size = 10)

p3 <- ggplot(s7_sample, aes(x = tapOut_hour, y = duration_minutes)) +
    geom_point(alpha = 0.2, size = 0.5, color = "#4DAF4A") +
    labs(
        title = "tapOut vs Duration (Z-scored)",
        x = "tapOut_hour (Z)", y = "duration_minutes (Z)"
    ) +
    theme_minimal(base_size = 10)

combined <- arrangeGrob(p1, p2, p3, ncol = 3)
ggsave(file.path(OUT_DIR, "08_step7_pairwise_scatter.png"), combined,
    width = 15, height = 5, dpi = 150
)
cat("  Saved: 08_step7_pairwise_scatter.png\n")

# Head of final data
cat("  Head tj180_final.csv:\n")
print(head(s7, 5))
write_csv(head(s7, 10), file.path(OUT_DIR, "08_step7_head.csv"))
cat("  Saved: 08_step7_head.csv\n")

# ===================================================================
# 9. FULL PIPELINE RETENTION CHART
# ===================================================================
cat("\n[BONUS] Full Pipeline Retention Chart\n")

full_retention <- data.frame(
    Stage = c(
        "Raw (tj180.csv)", "S1: DateTime", "S2: Impute",
        "S3: Drop Incomplete", "S4: Temporal",
        "S5: Decimal Hour", "S6: Duration", "S7: Z-Score"
    ),
    Rows = c(
        nrow(raw), nrow(s1), nrow(s2), nrow(s3),
        nrow(s4), nrow(s5), nrow(s6), nrow(s7)
    ),
    stringsAsFactors = FALSE
)
full_retention$Stage <- factor(full_retention$Stage, levels = full_retention$Stage)
full_retention$Pct <- full_retention$Rows / nrow(raw) * 100

p <- ggplot(full_retention, aes(x = Stage, y = Rows, fill = Pct)) +
    geom_bar(stat = "identity", alpha = 0.8) +
    geom_text(
        aes(label = sprintf(
            "%s\n(%.1f%%)",
            format(Rows, big.mark = ","), Pct
        )),
        vjust = -0.2, size = 3
    ) +
    scale_fill_gradient(low = "#FEE08B", high = "#1A9850") +
    scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.15))) +
    labs(
        title = "Data Retention: Full Pipeline (Step 1-7)",
        subtitle = sprintf(
            "Raw: %s -> Final: %s (%.1f%% retained)",
            format(nrow(raw), big.mark = ","),
            format(nrow(s7), big.mark = ","),
            nrow(s7) / nrow(raw) * 100
        ),
        x = "", y = "Records"
    ) +
    theme_minimal(base_size = 11) +
    theme(
        plot.title = element_text(face = "bold", size = 14),
        axis.text.x = element_text(angle = 30, hjust = 1),
        legend.position = "none"
    )
ggsave(file.path(OUT_DIR, "09_full_pipeline_retention.png"), p,
    width = 12, height = 6, dpi = 150
)
cat("  Saved: 09_full_pipeline_retention.png\n")

# Correlation matrix of final features
cor_mat <- cor(s7)
cor_long <- as.data.frame(as.table(cor_mat))
names(cor_long) <- c("Var1", "Var2", "Correlation")

p <- ggplot(cor_long, aes(x = Var1, y = Var2, fill = Correlation)) +
    geom_tile(color = "white") +
    geom_text(aes(label = sprintf("%.3f", Correlation)), size = 5) +
    scale_fill_gradient2(
        low = "#2166AC", mid = "white", high = "#B2182B",
        midpoint = 0
    ) +
    labs(title = "Correlation Matrix -- Final Features (Z-scored)") +
    theme_minimal(base_size = 12) +
    theme(
        plot.title = element_text(face = "bold"),
        axis.title = element_blank()
    )
ggsave(file.path(OUT_DIR, "09_correlation_matrix.png"), p,
    width = 7, height = 6, dpi = 150
)
cat("  Saved: 09_correlation_matrix.png\n")

cat("\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat("VISUALISASI DATA PREPARATION SELESAI\n")
cat(paste0(rep("=", 70), collapse = ""), "\n")
cat(sprintf("  Output directory: %s/\n", OUT_DIR))
cat(sprintf("  Total files: %d\n\n", length(list.files(OUT_DIR))))
