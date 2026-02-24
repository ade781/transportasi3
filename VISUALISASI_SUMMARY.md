# 🎨 VISUALISASI MASTER INDEX

## 📋 QUICK REFERENCE TABLE

### ARM Visualizations (Proof: PER-CLUSTER EXECUTION)

| File | Purpose | Key Insight | Must-See? |
|------|---------|-------------|-----------|
| plot_cluster_comparison.png | Rules count & metrics by cluster | C5: 512 rules vs C1: 0 | ⭐⭐⭐ |
| plot_lift_confidence_by_cluster.png | Rules scattered by lift×conf (faceted) | 5 clusters have DIFFERENT rule patterns | ⭐⭐⭐ |
| plot_top10_rules_per_cluster.png | Top 10 association rules per cluster | Each cluster: unique top rules | ⭐⭐ |
| plot_rule_length_distribution.png | 2-item vs 3-item rules | C5 only: has 3-item rules | ⭐⭐ |
| plot_item_frequency_per_cluster.png | Top routes per cluster | C1≠C2≠C3≠C4 vs different routes | ⭐⭐⭐ |
| plot_cluster_bubble_characteristics.png | Bubble chart: nodes=cluster, size=rules | C5 dominates (512 vs 16) | ⭐⭐ |

**→ CONCLUSION**: All 6 ARM visualizations together PROVE that ARM was executed **INDEPENDENTLY per cluster**

---

### GMM Visualizations (Justification: K=5 OPTIMAL)

#### For Understanding K=5 Optimality:

| File | Purpose | Key Insight | Must-See? |
|------|---------|-------------|-----------|
| plot_bic_curve.png | BIC scores K=2,...,12 | K=5 is elbow point | ⭐⭐ |
| plot_silhouette.png | Silhouette coefficient by K | K=5 silhouette = 0.30 (high) | ⭐⭐ |
| plot_pca_biplot.png | 4D features → 2D PCA | 5 clusters clearly separated (68.6% var) | ⭐⭐⭐ |
| plot_feature_correlation.png | Correlation heatmap 4×4 | z_n_trips ⊥ z_n_days (r=0.22) | ⭐⭐ |

#### For Understanding 5 Behavioral Segments:

| File | Purpose | Key Insight | Must-See? |
|------|---------|-------------|-----------|
| plot_behavioral_profile_radar.png | 6 behavioral metrics per cluster | C1-C5 have distinct profiles | ⭐⭐⭐ |
| plot_behavior_heatmap.png | Same as above, heatmap format | Visual matrix comparison | ⭐⭐ |
| plot_cluster_scatter.png | 2D scatter (tapIn × duration) | 5 clusters visible in 2D | ⭐ |
| plot_cluster_profiles.png | Box/point plots per cluster | Summary statistics | ⭐ |

#### For Deep Technical Analysis:

| File | Purpose | Key Insight | Must-See? |
|------|---------|-------------|-----------|
| plot_feature_distributions.png | Distributions each feature/cluster | How 4D features vary | ⭐ |
| plot_pca_loadings.png | Feature contributions to PC1,PC2 | Which features drive separation | ⭐⭐ |
| plot_heatmap.png | Feature means per cluster | Heatmap of 4 features × 5 clusters | ⭐ |
| plot_correlation_heatmap.png | Same as correlation, ggplot2 format | More readable version | – |

---

## 🎯 RECOMMENDED VIEWING ORDER

### For Quick Understanding (5 visualizations, 10 min):
1. `plot_cluster_comparison.png` → Shows rule count difference
2. `plot_lift_confidence_by_cluster.png` → Proves per-cluster execution
3. `plot_item_frequency_per_cluster.png` → Different routes per cluster
4. `plot_pca_biplot.png` → K=5 cluster separation in 2D
5. `plot_behavioral_profile_radar.png` → 5 distinct behavioral segments

### For Complete Analysis (12 visualizations, 30 min):
**ARM (5 files)**:
1. plot_cluster_comparison.png
2. plot_lift_confidence_by_cluster.png
3. plot_top10_rules_per_cluster.png
4. plot_item_frequency_per_cluster.png
5. plot_rule_length_distribution.png

**GMM (7 files)**:
6. plot_feature_correlation.png
7. plot_pca_biplot.png
8. plot_pca_loadings.png
9. plot_bic_curve.png
10. plot_silhouette.png
11. plot_behavioral_profile_radar.png
12. plot_behavior_heatmap.png

---

## 📊 WHAT EACH VISUALIZATION PROVES

### ✅ ARM Per-Cluster Execution (Evidence Chain)

```
plot_cluster_comparison.png
    ↓ "C5 has 512 rules, C1 has 0 rules"
    ↓
plot_lift_confidence_by_cluster.png
    ↓ "Faceted: each cluster has DIFFERENT rule distributions"
    ↓
plot_item_frequency_per_cluster.png
    ↓ "Routes DIFFERENT per cluster"
    ↓
CONCLUSION: ARM executed INDEPENDENTLY per cluster ✓
```

### ✅ GMM K=5 Optimality (Evidence Chain)

```
plot_feature_correlation.png
    ↓ "4 features orthogonal: z_n_trips ⊥ z_n_days (r=0.22)"
    ↓
plot_pca_biplot.png + plot_pca_loadings.png
    ↓ "PC1 (36.7%) + PC2 (31.9%) = 68.6% variance"
    ↓
plot_bic_curve.png + plot_silhouette.png
    ↓ "K=5: BIC optimal, silhouette=0.30"
    ↓
CONCLUSION: K=5 is optimal ✓
```

---

## 💡 KEY MESSAGES

### For ARM:
✓ Setiap cluster punya patterns asosiasi YANG BERBEDA
✓ Cluster 5: 512 aturan dengan lift maksimal 240
✓ Cluster 1 & 4: tidak ada rules → patterns acak
✓ Membuktikan ARM dijalankan per cluster, bukan semua data

### For GMM:
✓ K=5 muncul dari 2 features baru (z_n_trips, z_n_days_month)
✓ 4 features ORTHOGONAL → membuka dimensi baru
✓ 5 clusters = 3 commuter types + casual + intensive
✓ PCA: 68.6% variance in 2D → K=5 valid & clear

---

## 📁 TOTAL VISUALIZATIONS: 23 PNG FILES

**ARM**: 6 new visualizations
**GMM**: 5 new + 12 existing = 17 visualizations
**Format**: All 120 DPI, ready for reports/slides



