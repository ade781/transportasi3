```mermaid
flowchart TB
classDef box fill:#ffffff,stroke:#333,stroke-width:1px,color:#000;

A[Dataset Awal]:::box
B[Seleksi Fitur Kontinu]:::box
C[GMM Fitting<br/>K = 2..10]:::box
D[Perhitungan BIC]:::box
E[Evaluasi Komposit<br/>BIC + Silhouette + Entropy]:::box
F[Pemilihan K Optimal]:::box
G[Penugasan Cluster]:::box
H[Profiling & Interpretasi]:::box
I[Dataset Final Berlabel]:::box

A --> B --> C --> D --> E --> F --> G --> H --> I
```
