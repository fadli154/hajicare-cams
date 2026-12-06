# CAMS HajiCare v4 — Context-Aware Multilingual Sign Language Gloss-to-Text

Repositori penelitian dan implementasi modul NLP **CAMS (Context-Aware Multilingual Sign Language Gloss-to-Text)** untuk aplikasi **HajiCare**. Modul ini mengubah urutan kata bahasa isyarat (*gloss*) hasil deteksi kamera MotionGRU (**BISINDO** 49 kelas dan **SIBI** 72 kelas) menjadi kalimat yang utuh dan sopan dalam **3 bahasa (Indonesia, Inggris, dan Arab MSA)** secara **100% offline** di Flutter.

---

## Struktur Direktori Proyek

| Folder | Isi Utama |
| :--- | :--- |
| `01 - Tinjauan Literatur (SLR)` | Protokol pencarian Publish or Perish, deduplikasi (1.655 → 1.388 bersih), screening, bibliometrik VOSviewer, PRISMA 2020, dan manuskrip final jurnal ELTIKOM v02 (`N = 28` studi inti / 83 sumber primer). |
| `02 - Dataset` | Dataset CAMS v4 Full Expanded: **1.321 kalimat unik** (1–10 token), **5.676 baris token**, **5.284 varian konteks C0–C3**, **3.963 target 3 bahasa**, dan **30 kasus fingerspelling** dengan **0 kebocoran pola**. |
| `03 - Notebook Google Colab` | Notebook eksperimen utama `HajiCare_CAMS_v4_Colab_AutoSave_Drive.ipynb` (pelatihan, ablasi C0–C3, confusion matrix, uji interaktif, dan ekspor artefak). |
| `04 - Artefak Model AI` | Model Colab terbaru (`cams_v4_offline_weights_colab.json` & `cams_v4_best_model_colab.joblib`), aturan semantic parser, template 3 bahasa, konfigurasi Safety Gate (`threshold = 0.30`), dan manifest SHA-256. |
| `05 - Hasil Eksperimen` | Grafik distribusi dataset, Confusion Matrix, Grafik Ablasi C0–C3, laporan per-kelas Colab, serta evaluasi uji komposisional, fingerspelling, campuran BISINDO-SIBI, Safety Gate, multibahasa, analisis error, dan latensi. |
| `06 - Integrasi Flutter HajiCare` | 4 berkas JSON produksi yang identik 100% dengan `C:\fadli\project\hajicare\assets\cams\`, skema kontrak I/O, 4 file service Dart produksi, dan laporan uji paritas Python vs Dart. |
| `07 - Laporan dan Dokumentasi` | 6 dokumen laporan teknis `.docx` yang tersinkronisasi penuh dengan hasil Colab terbaru. |

---

## Ringkasan Hasil Colab Terbaru (Dataset v4 Full, n = 1.321)

| Model (Skenario C3, TF-IDF Unigram+Bigram) | Val Macro-F1 | Test Acc (n=216) | Test Macro-F1 | Akurasi Kalimat 4–10 Token | Latensi |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Logistic Regression (`C=2.0`, Ekspor Offline Flutter)** | 0.8443 | **0.9306** | **0.9324** | **0.9313** | **0.0262 ms** |
| **Linear SVM (`Calibrated C=1.0`, Terbaik Validation C3)** | **0.8568** | 0.9213 | 0.9238 | 0.9125 | 0.0431 ms |

- **Campuran BISINDO–SIBI (Test n=216):** `MIXED_BISINDO_SIBI` (n=117) LR Acc **0.9487**; `SIBI_ONLY` (n=99) LR Acc **0.9091**.
- **Safety Gate (`threshold = 0.30`):** Ambiguity Clarification **100%** (18/18), OOV Rejection **100%** (15/15), Unsafe Translation **0%**.
- **Fingerspelling (n=30):** Explicit CER **0.0000** (26/26), Missing-Boundary Clarification **100%** (4/4).
- **Integrasi Flutter HajiCare:** 4 berkas di `06 - Integrasi Flutter HajiCare/01 - Aset Produksi Flutter/` terverifikasi cocok 100% (MD5 match) dengan `C:\fadli\project\hajicare\assets\cams\`.
