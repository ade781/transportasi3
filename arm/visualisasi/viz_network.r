# ===================================================================
# VISUALISASI ARM — NETWORK GRAPH TOP RULES
# ===================================================================
# Tujuan : Menampilkan jaringan asosiasi antar rute berdasarkan
#          top rules dengan lift tertinggi. Node = rute, edge = rule,
#          ketebalan edge = confidence, warna node = degree.
# Input  : arm/hasil/top_rules.csv
# Output : arm/visualisasi/plot_rules_network.png
# ===================================================================

library(ggplot2,    warn.conflicts = FALSE)
library(readr,      warn.conflicts = FALSE)
library(dplyr,      warn.conflicts = FALSE)
library(tidyr,      warn.conflicts = FALSE)
library(igraph,     warn.conflicts = FALSE)
library(ggraph,     warn.conflicts = FALSE)
library(stringr,    warn.conflicts = FALSE)

cat("[viz_network] Membuat network graph rules...\n")

top_rules <- read_csv("arm/hasil/top_rules.csv",
                       show_col_types = FALSE)

if (nrow(top_rules) == 0) {
    # Fallback: gunakan rules_by_lift dan ambil top 20
    top_rules <- read_csv("arm/hasil/rules_by_lift.csv",
                          show_col_types = FALSE) %>%
        head(20)
}

cat(sprintf("    Jumlah rules untuk network: %d\n", nrow(top_rules)))

# Gunakan kolom lhs_str / rhs_str jika tersedia, fallback regex dari rules
strip_braces <- function(x) str_trim(str_remove_all(x, "[\\{\\}]"))

if ("lhs_str" %in% names(top_rules) && "rhs_str" %in% names(top_rules)) {
    lhs_col <- "lhs_str"
    rhs_col <- "rhs_str"
} else {
    # Fallback: parse dari kolom rules "{A,B} => {C}"
    top_rules <- top_rules %>%
        mutate(
            lhs_str = str_extract(rules, "(?<=\\{)[^\\}]+(?=\\})"),
            rhs_str = str_extract(rules, "(?<==> \\{)[^\\}]+(?=\\})")
        )
    lhs_col <- "lhs_str"
    rhs_col <- "rhs_str"
}

# Expand ke edge list (setiap item LHS → item RHS)
edges <- top_rules %>%
    mutate(
        lhs_items = lapply(str_split(strip_braces(.data[[lhs_col]]), ","),
                           function(x) str_trim(x)),
        rhs_items = lapply(str_split(strip_braces(.data[[rhs_col]]), ","),
                           function(x) str_trim(x))
    ) %>%
    tidyr::unnest(lhs_items) %>%
    tidyr::unnest(rhs_items) %>%
    rename(from = lhs_items, to = rhs_items) %>%
    select(from, to, support, confidence, lift) %>%
    filter(!is.na(from), !is.na(to), from != "", to != "")

cat(sprintf("    Edge setelah parsing: %d\n", nrow(edges)))

if (nrow(edges) == 0) {
    cat("    [SKIP] Tidak ada edges valid untuk network graph.\n")
    stop("Tidak ada edges valid untuk network graph.")
}

# Buat graf
g <- graph_from_data_frame(edges, directed = TRUE)

# Hitung degree untuk warna node
V(g)$degree <- degree(g, mode = "total")

# Buat label pendek (maks 30 karakter)
V(g)$label_short <- str_trunc(V(g)$name, 28, ellipsis = "…")

# Plot
set.seed(42)
p <- ggraph(g, layout = "fr") +
    geom_edge_link(
        aes(width = confidence, alpha = lift),
        arrow = arrow(length = unit(3, "mm"), type = "closed"),
        end_cap   = circle(4, "mm"),
        color     = "#2C7BB6"
    ) +
    scale_edge_width_continuous(range = c(0.4, 2.5),
                                name = "Confidence") +
    scale_edge_alpha_continuous(range = c(0.3, 0.9),
                                name = "Lift") +
    geom_node_point(aes(size = degree, color = degree)) +
    scale_color_gradient(low = "#ABDDA4", high = "#D7191C",
                         name = "Degree") +
    scale_size_continuous(range = c(3, 10), guide = "none") +
    geom_node_label(
        aes(label = label_short),
        repel      = TRUE,
        size       = 2.5,
        fill       = "white",
        label.size = 0.2,
        alpha      = 0.85
    ) +
    labs(
        title    = "Network Asosiasi Rute TransJakarta",
        subtitle = paste0("Top ", nrow(top_rules),
                          " rules  |  Node = rute  |  Edge = aturan asosiasi")
    ) +
    theme_graph(base_family = "sans") +
    theme(
        plot.title    = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(color = "gray40", size = 11),
        legend.position = "right"
    )

ggsave("arm/visualisasi/plot_rules_network.png",
       plot = p, width = 14, height = 10, dpi = 150)
cat("[viz_network] Tersimpan: arm/visualisasi/plot_rules_network.png\n")
