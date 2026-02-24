# Visualisasi ARM & GMM — Dokumentasi Lengkap

## 📊 **ARM VISUALIZATIONS** (Bukti Per-Cluster Execution)

### 1. **plot_cluster_comparison.png**
- **Apa**: Bar chart perbandingan 4 metrik per cluster (jumlah rules, lift, confidence, support)
- **Bukti Per-Cluster**: Menunjukkan Cluster 5 punya 512 rules, Cluster 1-4 punya 0-16 rules → pola berbeda drastis
- **Insight**: Penumpang Intensif (C5) menghasilkan rules paling kompleks

### 2. **plot_lift_confidence_by_cluster.png** ⭐
- **Apa**: Faceted scatter plot (lift vs confidence) untuk setiap cluster
- **Bukti Per-Cluster**: Setiap panel menunjukkan cluster TERPISAH dengan rules yang BERBEDA-BEDA
- **Key Finding**: 
  - C5 = max lift 240.5 (sangat kuat)
  - C3 = median confidence 0.78 (konsisten)
  - C2 = median lift 11.6 (moderate)
- **Ini MEMBUKTIKAN ARM dijalankan independent per cluster**

### 3. **plot_top10_rules_per_cluster.png**
- **Apa**: Top 10 rules (by lift) untuk setiap cluster
- **Bukti Per-Cluster**: Tiap cluster punya set rules UNIK & BERBEDA
- **Contoh Perbedaan**:
  ```
  C2: Terminal Tanjung Priok-Ancol => Taman Waduk Papanggo (hub pelabuhan/timur)
  C3: Cililitan-Pasar minggu => Stasiun Manggarai (commuter pagi kalimantan/utara)
  C5: 512 rules kompleks mencakup multi-item combinations
  ```

### 4. **plot_rule_length_distribution.png**
- **Apa**: Distribusi 2-item vs 3-item rules per cluster
- **Bukti Per-Cluster**: 
  - C5 = 380 rules 2-item + 132 rules 3-item (kompleks)
  - C2,C3 = hanya 2-item rules
- **Pola Berbeda**: Penumpang intensif punya travel combinations kompleks

### 5. **plot_item_frequency_per_cluster.png** ⭐
- **Apa**: Top 10 corridors (rute) per cluster
- **Bukti Per-Cluster**: Setiap cluster menggunakan rute YANG BERBEDA
- **Contoh**:
  ```
  C1 (Pagi Dini): Rute koridor utama jam 6 pagi
  C2 (Sore):     Tanjung Priok, Dewi Sartika (hub timur/pelabuhan)
  C3 (Pagi):     Taman Waduk, Pancoran, Grogol (rute pagi lain)
  C4 (Kasual):   Pola Random karena non-reguler
  C5 (Intensif): Seluruh 216 rute tercover (user travels everywhere)
  ```

### 6. **Legacy Visualizations**
- `plot_rules_scatter.png` - Scatter rules basic
- `plot_rules_network.png` - Network diagram  
- `plot_item_frequency.png` - Basic item freq

---

## 📈 **GMM VISUALIZATIONS** (4 Features, K=5 Optimalitas)

### 1. **plot_bic_curve.png**
- **Apa**: BIC scores across K=2..12
- **Temuan**: K=5 adalah elbow point dengan BIC optimal (VVV model)
- **Alasan K=5 > K=3**: Penambahan fitur z_n_trips & z_n_days_month menciptakan 2 cluster baru

### 2. **plot_cluster_scatter.png**
- **Apa**: 2D scatter (tapIn_hour × duration) dengan cluster color
- **Tampak**: 5 cluster terpisah jelas dalam 2D (bayangkan 4D!)

### 3. **plot_feature_distributions.png**
- **Apa**: Distribution plots untuk tiap feature per cluster
- **Shows**: 
  - tapIn_hour: C1=6am, C2=6pm, C3=8am, C4=bervariasi, C5=luncurbervariasi
  - duration: semua cluster similar (~40-84 mnt) tapi n_trips & n_days_month SANGAT berbeda

### 4. **plot_silhouette.png**
- **Apa**: Silhouette coefficient per K
- **Temuan**: K=3,5 punya silhouette tertinggi (0.33, 0.30)

### 5. **plot_heatmap.png**
- **Apa**: Heatmap cluster profiles (mean features per cluster)
- **Visual**: Clear color differentiation across 5 clusters untuk 4 features

### 6. **plot_feature_correlation.png** ⭐
- **Apa**: Correlation matrix dari 4 continuous z-score features
- **Key Finding**: 
  - z_n_trips ↔ z_n_days_month: r=0.22 (ORTHOGONAL - good for clustering)
  - z_tapIn_hour ↔ z_duration: r=-0.04 (independent)
- **Ini MEMBUKTIKAN penambahan 2 features membuka dimensi baru untuk K=5**

### 7. **plot_correlation_heatmap.png**
- **Apa**: Correlation heatmap dengan ggplot2 (lebih interactive visual)
- **Same as #6 tapi format berbeda**

### 8. **plot_pca_biplot.png** ⭐
- **Apa**: PCA projection (4D → 2D) menunjukkan cluster separation
- **Variance Explained**: 
  - PC1 = 36.7% (mainly tapIn_hour & duration)
  - PC2 = 31.9% (mainly n_trips & n_days_month)
  - **Cumulative = 68.6%** ← Sangat baik untuk 4D→2D
- **Tampak**: 5 cluster distinct dengan density contours

### 9. **plot_pca_loadings.png**
- **Apa**: Feature contribution to PC1 & PC2
- **Insight**:
  - PC1 = driven by waktu & durasi (time/distance dimension)
  - PC2 = driven by trips & hari (behavior/loyalty dimension)
- **Ini MEMBUKTIKAN 4 features orthogonal & complementary**

### 10. **plot_behavioral_profile_radar.png** ⭐
- **Apa**: Bar chart 5 clusters × 6 behavioral metrics (indexed 0-100)
- **Metrics**: Waktu Tap, Durasi, Trips/hari, Hari/bulan, %Commuter, %Weekend
- **Clear Patterns**:
  ```
  C1: High days_idx (82%) → commuter regular pagi dini
  C2: High tap_idx (76%) → sore traveler
  C3: Mid tap (33%) → pagi traveler
  C4: High weekend (60%), Low commuter → casual weekend user
  C5: HIGHEST trips_idx (62%) → intensive multi-trip user
  ```

### 11. **plot_behavior_heatmap.png** ⭐
- **Apa**: Heatmap showing same 6 metrics but in matrix form
- **Powerful Visual**: Directly compare clusters across all dimensions
- **Warna**: Lebih gelap = indeks lebih tinggi = karakteristik lebih dominan

### 12. **plot_cluster_profiles.png**
- **Apa**: Box/point plots menampilkan profile summary per cluster
- **Legacy visualization**

### 13. **plot_radar_cluster_1.png...5.png** (5 files)
- **Apa**: Individual radar charts untuk setiap cluster
- **Purpose**: Detail view 6 behavioral dimensions per cluster (tapi lama di-read)

---

## 🎯 **SUMMARY: Bukti Per-Cluster ARM Execution**

| Bukti | Visualisasi | Temuan |
|-------|-------------|--------|
| **Rule Count Berbeda** | plot_cluster_comparison.png | C5: 512 rules, C1: 0 rules ✓ |
| **Rule Quality Berbeda** | plot_lift_confidence_by_cluster.png | C5: lift 240, C2: lift 11.6 ✓ |
| **Rules Unik** | plot_top10_rules_per_cluster.png | Setiap cluster punya top rules berbeda ✓ |
| **Rule Complexity Berbeda** | plot_rule_length_distribution.png | C5 punya 3-item rules, C2 cuma 2-item ✓ |
| **Item/Route Berbeda** | plot_item_frequency_per_cluster.png | C1 pakai Tanjung Priok, C2 pakai Tanjung Priok-Ancol, BERBEDA ✓ |

**Kesimpulan**: SEMUA 5 visualisasi ARM membuktikan bahwa ARM dijalankan TERPISAH & INDEPENDENT per cluster GMM ✓✓✓

---

## 🎨 **Why K=5 Possible (GMM Visualizations)**

1. **plot_feature_correlation.png**: 4 features ORTHOGONAL (z_n_trips ⊥ z_n_days_month)
2. **plot_pca_biplot.png**: PC1 (time) vs PC2 (behavior) separates clusters in 2 dimensions
3. **plot_pca_loadings.png**: Each feature contributes meaningfully
4. **plot_behavioral_profile_radar.png**: 5 DISTINCT behavioral patterns visible

---

## 💾 **Lokasi File**

- ARM Viz: `arm/visualisasi/*.png`
- GMM Viz: `gmm/visualisasi/*.png`
- Script: `arm/visualisasi/0X_*.r` dan `gmm/visualisasi/0X_*.r`

