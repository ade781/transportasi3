# ===================================================================
# STEP 00 — CEK MISSING VALUES
# ===================================================================
# Input  : tj180.csv (raw)
# Output : tampilan di konsol (tidak menyimpan file)
# ===================================================================

library(readr)
library(dplyr, warn.conflicts = FALSE)

cat("\n", strrep("=", 55), "\n")
cat(" STEP 00 — CEK MISSING VALUES\n")
cat(strrep("=", 55), "\n\n")

raw <- read_csv("tj180.csv", show_col_types = FALSE)
cat(
    "Raw data:", format(nrow(raw), big.mark = ","), "baris x",
    ncol(raw), "kolom\n\n"
)

# --- Hitung missing per kolom ---
miss_count <- colSums(is.na(raw))
miss_pct <- round(miss_count / nrow(raw) * 100, 2)

miss_df <- data.frame(
    Kolom      = names(miss_count),
    Missing    = miss_count,
    Persen     = miss_pct,
    row.names  = NULL
) %>% arrange(desc(Missing))

# --- Tampilkan tabel ---
cat(sprintf("%-28s %10s %8s\n", "Kolom", "Missing", "%"))
cat(strrep("-", 50), "\n")
for (i in seq_len(nrow(miss_df))) {
    flag <- if (miss_df$Persen[i] > 50) " !! TINGGI" else if (miss_df$Persen[i] > 0) " !" else ""
    cat(sprintf(
        "%-28s %10s %7.2f%%%s\n",
        miss_df$Kolom[i],
        format(miss_df$Missing[i], big.mark = ","),
        miss_df$Persen[i],
        flag
    ))
}

# --- Ringkasan ---
n_bersih <- sum(miss_df$Missing == 0)
n_kotor <- sum(miss_df$Missing > 0)

cat(strrep("-", 50), "\n")
cat(sprintf("Kolom tanpa missing : %d\n", n_bersih))
cat(sprintf("Kolom ada missing   : %d\n", n_kotor))
cat(sprintf(
    "Total missing cells : %s\n",
    format(sum(miss_df$Missing), big.mark = ",")
))

# --- Cek duplikat transID ---
n_dup <- sum(duplicated(raw$transID, incomparables = NA))
cat(sprintf(
    "\nDuplikat transID    : %s\n",
    format(n_dup, big.mark = ",")
))

# --- Tipe data tiap kolom ---
cat("\nTipe data kolom:\n")
for (col in names(raw)) {
    cat(sprintf("  %-28s %s\n", col, class(raw[[col]])[1]))
}

cat("\n", strrep("=", 55), "\n")
cat(" STEP 00 SELESAI\n")
cat(strrep("=", 55), "\n\n")
