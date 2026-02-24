# ===================================================================
# GMM STEP 01 — PEMAHAMAN DATA (DATA UNDERSTANDING)
# ===================================================================
# Tujuan : Mengeksplorasi karakteristik seluruh fitur pada dataset
#          tj180_final.csv sebelum proses clustering. Tahap ini
#          mengidentifikasi distribusi data, deteksi outlier, korelasi
#          antar fitur, dan menentukan fitur yang sesuai untuk GMM.
#
# Catatan statistik penting:
#   - GMM mengasumsikan setiap komponen mengikuti distribusi Gaussian
#     multivariat. Variabel biner (is_weekend, is_commuter) tidak
#     memenuhi asumsi ini — keduanya akan digunakan sebagai variabel
#     PROFILING, bukan sebagai fitur clustering.
#
#   Fitur clustering (kontinu, 4 fitur):
#     z_tapIn_hour, z_duration_minutes, z_n_trips, z_n_days_month
#   Fitur profiling (biner, dikecualikan dari GMM):
#     is_weekend, is_commuter
#
# Input  : tj180_final.csv
# Output : gmm/hasil/feature_stats.csv     — statistik deskriptif
#          gmm/hasil/normality_test.csv    — hasil uji normalitas
# ===================================================================

library(dplyr,    warn.conflicts = FALSE)
library(readr,    warn.conflicts = FALSE)
library(moments,  warn.conflicts = FALSE)   # skewness, kurtosis

cat("\n", strrep("=", 60), "\n")
cat(" GMM STEP 01 — PEMAHAMAN DATA\n")
cat(strrep("=", 60), "\n\n")

# --- [1] Load data ---
cat("[1] Load data input\n")
df <- read_csv("tj180_final.csv", show_col_types = FALSE)
cat(sprintf("    Dimensi : %s baris × %d kolom\n",
            format(nrow(df), big.mark = ","), ncol(df)))
cat(sprintf("    Kolom   : %s\n\n", paste(names(df), collapse = ", ")))

# --- [2] Statistik deskriptif ---
cat("[2] Statistik deskriptif per fitur\n")

stats_list <- lapply(names(df), function(col) {
    x <- df[[col]]
    data.frame(
        fitur   = col,
        tipe    = if (length(unique(x)) <= 2) "biner" else "kontinu",
        min     = round(min(x,  na.rm = TRUE), 4),
        q25     = round(quantile(x, 0.25, na.rm = TRUE), 4),
        median  = round(median(x, na.rm = TRUE), 4),
        mean    = round(mean(x,   na.rm = TRUE), 4),
        q75     = round(quantile(x, 0.75, na.rm = TRUE), 4),
        max     = round(max(x,  na.rm = TRUE), 4),
        sd      = round(sd(x,   na.rm = TRUE), 4),
        skewness  = round(skewness(x, na.rm = TRUE), 4),
        kurtosis  = round(kurtosis(x, na.rm = TRUE), 4),
        n_unique  = length(unique(x))
    )
})
feature_stats <- bind_rows(stats_list)

cat("\n")
print(as.data.frame(feature_stats), row.names = FALSE)

# --- [3] Korelasi antar fitur ---
cat("\n[3] Matriks korelasi (Pearson)\n")
cor_mat <- round(cor(df, use = "complete.obs"), 4)
print(cor_mat)

# Interpretasi korelasi penting
cat("\n    Interpretasi:\n")
cont_cols <- c("z_tapIn_hour","z_duration_minutes","z_n_trips","z_n_days_month")
cat("\n    Korelasi antar fitur KONTINU (calon fitur GMM):\n")
cor_cont <- round(cor(df[,cont_cols]), 4)
print(cor_cont)
cat("\n    Korelasi fitur kontinu ↔ biner:\n")
cor_pairs <- list(
    c("z_tapIn_hour",   "is_weekend"),
    c("z_tapIn_hour",   "is_commuter"),
    c("z_n_trips",      "is_commuter"),
    c("z_n_days_month", "is_commuter"),
    c("is_weekend",     "is_commuter")
)
for (p in cor_pairs) {
    cat(sprintf("    %-22s ↔ %-16s : r=%.4f\n",
                p[1], p[2], cor_mat[p[1], p[2]]))
}

# --- [4] Distribusi variabel biner ---
cat("\n[4] Distribusi variabel biner\n")
cat(sprintf("    is_weekend  : %d hari kerja (%.1f%%) | %d akhir pekan (%.1f%%)\n",
            sum(df$is_weekend == 0),
            100 * mean(df$is_weekend == 0),
            sum(df$is_weekend == 1),
            100 * mean(df$is_weekend == 1)))
cat(sprintf("    is_commuter : %d non-commuter (%.1f%%) | %d commuter (%.1f%%)\n",
            sum(df$is_commuter == 0),
            100 * mean(df$is_commuter == 0),
            sum(df$is_commuter == 1),
            100 * mean(df$is_commuter == 1)))

# --- [5] Analisis fitur kontinu ---
cat("\n[5] Analisis fitur kontinu (calon fitur GMM)\n")
feat_labels <- c(
    z_tapIn_hour       = "jam tap-in (standarisasi)",
    z_duration_minutes = "durasi perjalanan (standarisasi)",
    z_n_trips          = "jumlah trip per hari (standarisasi)",
    z_n_days_month     = "hari aktif per bulan / loyalitas (standarisasi)"
)
for (f in names(feat_labels)) {
    skew <- skewness(df[[f]])
    kurt <- kurtosis(df[[f]])
    cat(sprintf("\n    %s — %s\n", f, feat_labels[f]))
    cat(sprintf("      Skewness = %.4f  → %s\n", skew,
                ifelse(abs(skew) < 0.5, "mendekati simetris (ok untuk GMM)",
                       "miring — GMM multi-komponen tetap sesuai")))
    cat(sprintf("      Kurtosis = %.4f  → %s\n", kurt,
                ifelse(kurt < 5, "ringan (ok untuk GMM)",
                       "ekor berat — GMM fleksibel menangani ini")))
}

# --- [6] Uji normalitas (Kolmogorov-Smirnov pada subsample) ---
cat("\n[6] Uji normalitas Kolmogorov-Smirnov (subsample n=2000)\n")
cat("    (KS test: H0 = distribusi normal; p > 0.05 → terima H0)\n")
set.seed(42)
samp_idx <- sample(nrow(df), 2000)
cont_feat_ks <- c("z_tapIn_hour","z_duration_minutes","z_n_trips","z_n_days_month")
norm_results <- do.call(rbind, lapply(cont_feat_ks, function(f) {
    suppressWarnings(kt <- ks.test(scale(df[[f]][samp_idx]), "pnorm"))
    data.frame(
        fitur        = f,
        ks_stat      = round(kt$statistic, 4),
        p_value      = round(kt$p.value,   4),
        normal       = kt$p.value > 0.05,
        interpretasi = ifelse(kt$p.value > 0.05,
            "distribusi mendekati normal",
            "tidak normal — GMM mixture of Gaussians tetap sesuai")
    )
}))
print(as.data.frame(norm_results), row.names = FALSE)

# --- [7] Keputusan fitur ---
cat("\n[7] Keputusan pemilihan fitur untuk GMM\n")
cat("    DIPILIH (4 fitur kontinu):\n")
cat("      z_tapIn_hour       — KAPAN penumpang bepergian\n")
cat("      z_duration_minutes — SEBERAPA JAUH (proxy jarak)\n")
cat("      z_n_trips          — INTENSITAS perjalanan per hari\n")
cat("      z_n_days_month     — LOYALITAS / frekuensi bulanan\n")
cat("      Alasan : Keempat fitur merepresentasikan dimensi\n")
cat("               berbeda (waktu, jarak, intensitas, loyalitas)\n")
cat("               dan semuanya kontinu — sesuai asumsi GMM.\n\n")
cat("    DIKECUALIKAN: is_weekend, is_commuter\n")
cat("      Alasan : Variabel biner — melanggar asumsi Gaussian.\n")
cat("               Digunakan hanya sebagai variabel PROFILING.\n")

# --- [8] Simpan output ---
cat("\n[8] Simpan output\n")
write_csv(feature_stats, "gmm/hasil/feature_stats.csv")
cat("    feature_stats.csv\n")
write_csv(norm_results,   "gmm/hasil/normality_test.csv")
cat("    normality_test.csv\n\n")

cat(strrep("=", 60), "\n")
cat(" GMM STEP 01 SELESAI\n")
cat(strrep("=", 60), "\n\n")
