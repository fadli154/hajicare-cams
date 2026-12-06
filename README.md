# HajiCare-CAMS: Penerjemah Gloss Bahasa Isyarat (BISINDO & SIBI) ke Kalimat Multibahasa Offline

[![Offline Flutter Engine](https://img.shields.io/badge/Deployment-100%25_Offline_Flutter-02569B?style=flat-square)](06%20-%20Integrasi%20Flutter%20HajiCare/03%20-%20Implementasi%20Engine%20Dart/)
[![Dataset v4](https://img.shields.io/badge/Dataset_v4-1.321_Ujaran_%7C_121_Label-2E7D32?style=flat-square)](05%20-%20Hasil%20Eksperimen/01%20-%20Statistik%20Dataset/cams_v4_dataset_distributions.png)
[![Colab Notebook](https://img.shields.io/badge/Colab-hajicare__cams.ipynb-F9AB00?style=flat-square)](03%20-%20Notebook%20Google%20Colab/hajicare_cams.ipynb)
[![Test Accuracy](https://img.shields.io/badge/Test_Acc-93.06%25_%7C_F1_0.9324-1565C0?style=flat-square)](05%20-%20Hasil%20Eksperimen/03%20-%20Studi%20Ablasi%20Konteks%20C0-C3/CAMS_v4_Ablation_Comparison_2Color_Colab.png)
[![Python vs Dart Parity](https://img.shields.io/badge/Python_vs_Dart-10%2F10_PASS-00695C?style=flat-square)](06%20-%20Integrasi%20Flutter%20HajiCare/04%20-%20Uji%20Paritas%20Python%20vs%20Flutter/)

> **Peneliti:** Fadli Hifziansyah (NIM `241730042`)  
> **Institusi:** Jurusan Informatika, UIN Sultan Maulana Hasanuddin Banten  
> **Topik:** *Context-Aware Multilingual Sign-to-Text Realizer* (**CAMS**) untuk Modul Komunikasi Jamaah Tuli di Aplikasi **HajiCare**

---

## Daftar Isi

1. [Gambaran Sederhana Masalah yang Diselesaikan](#1-gambaran-sederhana-masalah-yang-diselesaikan)
2. [Alur Penelitian dari Awal Sampai Produksi](#2-alur-penelitian-dari-awal-sampai-produksi)
3. [Langkah 1: Tinjauan Literatur Sistematis (SLR), Gap, dan Kebaruan](#3-langkah-1-tinjauan-literatur-sistematis-slr-gap-dan-kebaruan)
4. [Langkah 2: Membangun Dataset Tersusun (v4 Full)](#4-langkah-2-membangun-dataset-tersusun-v4-full)
5. [Langkah 3: Arsitektur Sistem, Model, dan Algoritma CAMS](#5-langkah-3-arsitektur-sistem-model-dan-algoritma-cams)
6. [Langkah 4: Hasil Akhir Eksperimen Google Colab](#6-langkah-4-hasil-akhir-eksperimen-google-colab)
7. [Langkah 5: Integrasi Offline di Aplikasi Flutter HajiCare](#7-langkah-5-integrasi-offline-di-aplikasi-flutter-hajicare)
8. [Struktur Folder Proyek](#8-struktur-folder-proyek)
9. [Cara Menjalankan dan Menguji Ulang](#9-cara-menjalankan-dan-menguji-ulang)
10. [Keterbatasan yang Masih Perlu Diperbaiki](#10-keterbatasan-yang-masih-perlu-diperbaiki)

---

## 1. Gambaran Sederhana Masalah yang Diselesaikan

Saat kamera ponsel mengenali gerakan tangan (bahasa isyarat **BISINDO** dan **SIBI**) lewat model penglihatan komputer *MotionGRU*, hasil yang keluar baru berupa potongan kata baku bernama **teks gloss**. Kata-kata ini masih kaku, tanpa imbuhan, dan tanpa konteks lokasi.

```text
Input Kamera (MotionGRU) :  SAYA  +  SAKIT  +  DEMAM   [Konteks: Klinik, Jamaah]
Jika Tanpa CAMS          :  "saya sakit demam" (kaku, membingungkan di luar negeri)

Keluaran CAMS (Offline)  :
  - Indonesia : "Mohon maaf, saya mengalami demam. Bisakah diperiksa di klinik?"
  - Inggris   : "Excuse me, I have a fever. Could I be examined at the clinic?"
  - Arab MSA  : "عفوًا، أعاني من حمى. هل يمكن فحصي في العيادة؟"
```

Selain menerjemahkan potongan kata menjadi kalimat sopan dalam tiga bahasa (Indonesia, Inggris, dan Arab Fusha/MSA), mesin **CAMS** juga menjaga keamanan. Jika input kamera meragukan, mengandung kata di luar kamus, atau ambigu seperti kata tunggal `"obat"`, sistem menahan terjemahan dan meminta klarifikasi agar petugas kesehatan tidak salah paham. Semua proses berjalan **100% offline** di dalam aplikasi Flutter HajiCare karena jaringan seluler di area Masjidil Haram atau Mina sering padat dan tidak stabil.

---

## 2. Alur Penelitian dari Awal Sampai Produksi

Penelitian ini berjalan dalam lima tahap berurutan agar setiap angka di laporan, skrip pelatihan, dan aplikasi Flutter selalu terikat pada bukti yang sama:

```mermaid
flowchart LR
    S1["Langkah 1: SLR PRISMA 2020 (81 Studi 2023-2026)"] --> S2["Langkah 2: Dataset Relasional v4 (8 Tabel, 1.321 Ujaran)"]
    S2 --> S3["Langkah 3: Desain Model TF-IDF + Regresi Logistik & Safety Gate"]
    S3 --> S4["Langkah 4: Eksperimen Colab (Ablasi C0-C3 & Uji 3 Bahasa)"]
    S4 --> S5["Langkah 5: Ekspor JSON (263 KB) & Paritas Dart 10/10"]
```

---

## 3. Langkah 1: Tinjauan Literatur Sistematis (SLR), Gap, dan Kebaruan

Sebelum merancang model, kami menyaring literatur ilmiah tahun **2023-2026** menggunakan protokol **PRISMA 2020** dan analisis pemetaan kata kunci **VOSviewer**. Dari **1.655 catatan mentah** hasil penelusuran basis data akademik, sebanyak 237 data duplikat/kosong dan 30 artikel ter-retraksi dibuang. Setelah penyaringan judul/abstrak terhadap 1.388 studi dan penilaian kelayakan teks penuh terhadap 146 studi *open-access* plus 7 referensi silang, diperoleh **81 sumber primer unik** (28 studi inti dan 53 studi pendukung) serta total **91 referensi terverifikasi**.

### Komparasi Studi Sebelumnya, Celah Riset (Gap), dan Kebaruan CAMS

| ID Gap | Kondisi Studi Sebelumnya (2023-2026) | Celah (*Research Gap*) yang Ditemukan | Kebaruan (*Novelty*) yang Ditawarkan CAMS |
| :--- | :--- | :--- | :--- |
| **GAP-01** (Cakupan Bahasa Isyarat) | Riset BISINDO dan SIBI umumnya berhenti pada pengenalan gestur terpisah atau terjemahan *Text-to-Gloss*. | Belum ada sistem *Gloss-to-Text* yang menyatukan label campuran BISINDO dan SIBI dalam satu alur. | Menyatukan **121 label** MotionGRU (49 BISINDO + 72 SIBI) ke **85 konsep kanonik** netral-dialek. |
| **GAP-02** (Urutan Kata Panjang) | Akurasi pengenalan gestur turun tajam saat isyarat dirangkai beruntun (contoh studi: recall 45,45%). | Terjemahan antar-kata gagal menangkap hubungan peran pelaku, keluhan, lokasi, dan objek. | Pemetaan *Compositional Frame* berbasis 10 *intent* untuk merakit kalimat 1 hingga 10 token. |
| **GAP-03** (Konteks Lokasi & Peran) | Sebagian besar *Gloss-to-Text* memproses kata tanpa konteks, atau memakai LLM dialog yang berat. | Kata pendek seperti `"makan"` atau `"bantu"` bermakna beda bagi jamaah di hotel vs petugas di klinik. | Fitur konteks ringan terpisah (`LOC_*` dan `ROLE_*`) melalui ablasi terkontrol **C0-C3**. |
| **GAP-04** (Tiga Bahasa Ibadah) | Studi multibahasa fokus ke pasangan bahasa global (ASL/CSL ke Inggris) dan rawan kebocoran konteks. | Belum ada mesin realisasi serentak Indonesia-Inggris-Arab MSA untuk domain haji/umrah. | Realisasi templat deterministik 3 bahasa dengan kebocoran konteks **0%**. |
| **GAP-05** (Keamanan Klinis) | LLM generatif berisiko menambah gejala palsu, menghilangkan kata penting, atau salah menafsirkan isyarat. | Risiko halusinasi sangat berbahaya saat dipakai jamaah melapor sakit di pos kesehatan. | **Safety Gate deterministik** (`REJECT_OOV`, `REQUEST_CLARIFICATION`, `ABSTAIN_LOW_CONFIDENCE`). |
| **GAP-06** (Kendala Offline) | Video Transformer dan LLM membutuhkan GPU *cloud* dan kuota internet stabil. | Sinyal di kerumunan haji sering terputus, sementara ponsel jamaah punya memori terbatas. | Bobot JSON **~263 KB**, berjalan 100% di CPU ponsel tanpa GPU dalam **< 0,05 ms** per ujaran. |

<p align="center">
  <img src="01%20-%20Tinjauan%20Literatur%20%28SLR%29/06%20-%20Manuskrip%20dan%20Lampiran%20SLR/SLR_Diagram_PRISMA_2020.png" alt="Diagram PRISMA 2020 SLR HajiCare CAMS" width="48%" />
  <img src="01%20-%20Tinjauan%20Literatur%20%28SLR%29/05%20-%20Analisis%20Bibliometrik%20VOSviewer/VOSviewer_Gabungan_Jaringan_dan_Kepadatan.png" alt="Peta Bibliometrik VOSviewer SLR" width="48%" />
</p>

Dokumen lengkap SLR dapat dibaca langsung pada naskah [SLR_Manuskrip_CAMS_HajiCare.pdf](01%20-%20Tinjauan%20Literatur%20%28SLR%29/06%20-%20Manuskrip%20dan%20Lampiran%20SLR/SLR_Manuskrip_CAMS_HajiCare.pdf).

---

## 4. Langkah 2: Membangun Dataset Tersusun (v4 Full)

Karena belum tersedia dataset kalimat *gloss* SIBI/BISINDO khusus komunikasi ibadah haji dan kesehatan, kami menyusun basis data relasional **8 tabel CSV** (total **17.932 baris**) yang disinkronkan langsung dengan kamus keluaran pengenal gestur *MotionGRU* di HajiCare.

### Ringkasan Skema Dataset v4

| Nama File Tabel | Jumlah Baris | Fungsi Utama di Dalam Penelitian |
| :--- | :---: | :--- |
| `CAMS_Gloss_Lexicon_v4.csv` | 327 | Pemetaan 121 label aktif (49 BISINDO + 72 SIBI) ke 85 konsep kanonik, 1 alias historis, dan 206 audit *out-of-scope*. |
| `CAMS_Utterances_v4.csv` | 1.321 | Ujaran *gloss* teranotasi lengkap dengan 10 kelas *intent*, tingkat kesopanan, dan flag tantangan. |
| `CAMS_Utterance_Tokens_v4.csv` | 5.676 | Pemecahan token per kata/huruf untuk menjaga akurasi konsep dan analisis keselarasan slot. |
| `CAMS_Semantic_Frames_v4.csv` | 10 | Definisi 10 bingkai makna utama (*HEALTH_REPORT*, *EMERGENCY_HELP*, *DIRECTION_QUERY*, dll.). |
| `CAMS_Context_Variants_v4.csv` | 5.284 | Variasi tiap ujaran pada empat tingkat konteks lokasi dan peran penutur (**C0** hingga **C3**). |
| `CAMS_Multilingual_Targets_v4.csv` | 3.963 | Target kalimat terjemahan standar yang sopan dalam bahasa Indonesia, Inggris, dan Arab MSA (1.321 per bahasa). |
| `CAMS_Fingerspelling_v4.csv` | 30 | Kasus ejaan huruf A-Z (26 ejaan eksplisit dan 4 rangkaian huruf tanpa spasi pemisah). |
| `CAMS_Split_Manifest_v4.csv` | 1.321 | Pembagian data berbasis `pattern_family_id` agar pola kalimat uji tidak pernah bocor ke data latih. |

### Distribusi Pembagian Data (*Anti-Leakage Split*)

Seluruh 1.321 ujaran dibagi secara ketat agar variasi pola kalimat (`pattern_family_id`) tidak tumpang tindih antara data latih dan data uji:
- **Train (898 ujaran):** untuk melatih vektorisasi TF-IDF dan bobot klasifikasi.
- **Validation (177 ujaran):** untuk memilih hiperparameter terbaik tanpa menyentuh data uji.
- **Test (216 ujaran):** untuk mengukur performa utama secara adil.
- **Ambiguity Challenge (18 ujaran) & Compositional Challenge (12 ujaran):** uji tekanan untuk kalimat berisiko ambigu dan susunan baru yang belum pernah dilihat model.

Berdasarkan komposisi sumber isyarat, dataset mencakup **729 ujaran campuran BISINDO-SIBI**, **561 ujaran SIBI murni**, dan **31 ujaran BISINDO murni**, dengan panjang kalimat mulai dari 1 kata (*SINGLE*: 16), 2-3 kata (*SHORT*: 446), 4-5 kata (*MEDIUM*: 601), hingga 6-10 kata (*LONG*: 258).

<p align="center">
  <img src="05%20-%20Hasil%20Eksperimen/01%20-%20Statistik%20Dataset/cams_v4_dataset_distributions.png" alt="Statistik Distribusi Dataset CAMS v4 Full" width="88%" />
</p>

---

## 5. Langkah 3: Arsitektur Sistem, Model, dan Algoritma CAMS

CAMS memisahkan tugas **pemahaman niat (*machine learning*)** dari tugas **perakitan kalimat multibahasa (*deterministic safety & frame engine*)**. Pemisahan ini membuat model tetap kecil, cepat dijelaskan saat audit klinis, dan bebas dari halusinasi kata.

```mermaid
flowchart TD
    IN["Input Gloss Mentah + Konteks (LOC_*, ROLE_*) + Skor Kamera"] --> T1["1. Normalisasi Token & Deteksi Fingerspelling (121 Label -> 85 Konsep)"]
    T1 --> GATE{"2. Pintu Keamanan Awal (OOV / Ambigu / Skor < 0.50?)"}
    GATE -- "Ya (Risiko Salah Arti)" --> CLAR["Tahan Terjemahan: REJECT_OOV / REQUEST_CLARIFICATION"]
    GATE -- "Aman" --> TFIDF["3. TF-IDF Vectorizer Unigram + Bigram (993 Fitur, L2 Norm)"]
    TFIDF --> LR["4. Regresi Logistik Multiklas (Softmax, C=2.0, 10 Intent)"]
    LR --> CONF{"5. Cek Probabilitas Puncak >= 0.30?"}
    CONF -- "Tidak (< 0.30)" --> ABST["ABSTAIN_LOW_CONFIDENCE: Minta Ulangi Isyarat"]
    CONF -- "Ya (>= 0.30)" --> FRAME["6. Compositional Frame Parser (Isi Slot: Pelaku, Keluhan, Lokasi)"]
    FRAME --> REAL["7. Multilingual Template Realizer (ID / EN / Arab MSA)"]
```

### Penjelasan Model dan Algoritma yang Digunakan

1. **Tokenization & Kanonisasi Leksikon:** Setiap label keluaran kamera dinormalisasi dan dipetakan lewat tabel kamus ke salah satu dari 85 konsep kanonik. Huruf tunggal berturut-turut (`B A T U K` atau dengan prefiks `SPELL_`) digabung kembali menjadi kata sebelum masuk ke pembobotan fitur.
2. **Ekstraksi Fitur TF-IDF (`ngram_range=(1,2)`, `sublinear_tf=True`, Normalisasi L2):** Mengubah teks *gloss* dan token konteks (`LOC_CLINIC`, `ROLE_PILGRIM`) menjadi **993 fitur angka**. Penggunaan *bigram* (pasangan dua kata berdekatan) membantu model membedakan kombinasi seperti `SAKIT` + `KEPALA` dari `SAKIT` + `PERUT` atau `MINUM` + `OBAT`.
3. **Klasifikasi Intent: Regresi Logistik Multiklas vs LinearSVC:** Kedua model linier ringan ini diadu pada eksperimen ablasi. **Regresi Logistik Multiklas** (`C=2.0`, *multinomial softmax*) dipilih untuk mesin produksi karena menghasilkan skor probabilitas terkalibrasi secara langsung (tanpa perlu kalibrasi *Platt scaling* tambahan), mencapai akurasi uji lebih tinggi, serta mudah ditulis ulang secara identik ke bahasa Dart lewat operasi perkalian titik (*dot product*) dan fungsi `exp/sum`.
4. **Safety Gate Deterministik:** Mengawal tiga kondisi kritis: memblokir token di luar leksikon (`REJECT_OOV`), menahan input ambigu atau ejaan huruf belum terpisah (`REQUEST_CLARIFICATION`), dan menolak prediksi dengan probabilitas puncak di bawah ambang batas **`0.30`** atau keyakinan kamera di bawah **`0.50`** (`ABSTAIN_LOW_CONFIDENCE`).
5. **Compositional Frame Realizer:** Mengambil *intent* terprediksi beserta peran token (*subject*, *symptom*, *target*, *location*, *time*, *urgency*) untuk mengisi templat kalimat sopan dalam bahasa Indonesia, Inggris, dan Arab MSA tanpa mengubah makna medis aslinya.

---

## 6. Langkah 4: Hasil Akhir Eksperimen Google Colab

Seluruh eksperimen pelatihan dan pengujian dijalankan di Google Colab melalui notebook [hajicare_cams.ipynb](03%20-%20Notebook%20Google%20Colab/hajicare_cams.ipynb) dan terdokumentasi di [05_Laporan_Implementasi_dan_Evaluasi_CAMS_v4.docx](07%20-%20Laporan%20dan%20Dokumentasi/05_Laporan_Implementasi_dan_Evaluasi_CAMS_v4.docx).

### A. Studi Ablasi Konteks C0-C3 (`TF-IDF Unigram+Bigram`, Data Uji `n=216`)

Tingkat konteks diuji bertahap dari tanpa konteks (**C0**), lokasi saja (**C1**), peran saja (**C2**), hingga gabungan lokasi + peran (**C3**):

| Varian Konteks | Regresi Logistik Val Macro F1 | **LR Test Acc** | **LR Test Macro F1** | **LR Long (4-10 Token)** | LR Latensi / Ujaran | LinearSVC Val Macro F1 | SVM Test Acc | SVM Test Macro F1 |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **C0** (Tanpa Konteks) | **0,8627** | 0,9259 | 0,9308 | 0,9313 | 0,0427 ms | **0,8606** | 0,9120 | 0,9141 |
| **C1** (Konteks Lokasi) | 0,8461 | 0,9306 | 0,9332 | 0,9313 | 0,0428 ms | 0,8405 | 0,9167 | 0,9171 |
| **C2** (Konteks Peran) | 0,8556 | **0,9306** | **0,9347** | 0,9313 | **0,0226 ms** | 0,8526 | 0,9120 | 0,9129 |
| **C3** (Lokasi + Peran) | 0,8443 | **0,9306** | **0,9324** | **0,9313** | **0,0262 ms** | 0,8568 | 0,9213 | 0,9238 |

Sebagai pembanding fitur, pemakaian *Unigram saja* `(1,1)` menghasilkan Test Macro F1 lebih rendah pada Regresi Logistik (`0,9034-0,9151`), membuktikan bahwa pasangan kata *Bigram* berperan menjaga akurasi kalimat panjang (`Long 4-10 = 0,9313`). Model **Regresi Logistik C3 Unigram+Bigram** (15 kesalahan dari 216 sampel uji, vs 17 kesalahan pada SVM) dipilih untuk diekspor ke Flutter karena mendukung konteks penuh lokasi serta peran dan tetap unggul pada ujaran campuran.

<p align="center">
  <img src="05%20-%20Hasil%20Eksperimen/03%20-%20Studi%20Ablasi%20Konteks%20C0-C3/CAMS_v4_Ablation_Comparison_2Color_Colab.png" alt="Perbandingan Studi Ablasi C0 sampai C3" width="48%" />
  <img src="05%20-%20Hasil%20Eksperimen/02%20-%20Klasifikasi%20Intent/CAMS_v4_Confusion_Matrix_2Color_Colab.png" alt="Confusion Matrix Klasifikasi 10 Intent" width="48%" />
</p>

Dari *confusion matrix*, kelas `TRANSPORT_INQUIRY` meraih **F1 1,0000** pada kedua model dan `COMPANION_ASSISTANCE` meraih **F1 0,9714**. Kesalahan tersisa terutama terjadi antara `ACCOMMODATION_INQUIRY` (Recall LR `0,7647`) dan `WORSHIP_FACILITY_INQUIRY` (Recall LR `0,7826`) akibat irisan kata aktivitas harian seperti `"mandi"` dan `"duduk"`.

### B. Ringkasan Evaluasi Sub-Komponen & Keamanan

| Dimensi Evaluasi | Sampel Uji | Hasil Utama yang Tercatat | Catatan Teknis |
| :--- | :---: | :--- | :--- |
| **Struktur Komposisional** | `test (216)` / `holdout (12)` | Slot F1 **0,9974** / 0,9951; Concept Pres. **0,9864** / 0,9504; Relation Acc **0,8287** / 0,6667 | Akurasi *intent* pada 12 pola baru (*compositional holdout*) = 0,7500 |
| **Campuran BISINDO-SIBI** | `mixed (117)` / `SIBI (99)` | **LR Mixed 94,87%** (SVM 94,02%); **LR SIBI 90,91%** (SVM 89,90%) | Kanonisasi leksikon sukses menjembatani variasi dua dialek |
| **Fingerspelling A-Z** | `26` eksplisit + `4` rapat | **100% Exact Match** (CER `0,0000`) pada eksplisit; **100% Klarifikasi** pada input rapat | Mencegah salah eja nama orang, blok tenda, atau nomor kamar |
| **Safety Gate** | `18` ambigu + `15` OOV | **100% Klarifikasi** (18/18), **100% Tolak OOV** (15/15), **0% Terjemahan Tidak Aman** | Ambang batas produksi: `prob >= 0,30` dan `camera_conf >= 0,50` |
| **Kualitas 3 Bahasa** | `test+holdout (228)` | **ID:** BLEU-1 `0,4579`, chrF `0,4654` \| **EN:** `0,4282`, `0,4480` \| **AR MSA:** `0,3252`, `0,3682` | **0% kebocoran konteks** di seluruh target multibahasa |
| **Paritas Python vs Dart** | `10` skenario penuh | **10/10 PASS** (`max_prob_abs_diff < 1e-12`, toleransi IEEE-754) | Perilaku di aplikasi Flutter identik secara matematis dengan Colab |

### C. Contoh Perilaku Mesin pada Skenario Nyata

| Skenario Masukan | Input *Gloss* & Konteks | Keputusan Mesin | Ringkasan Keluaran (ID / EN / MSA / Aksi) |
| :--- | :--- | :--- | :--- |
| **Kalimat Keluhan Campuran** | `SAYA SAKIT DEMAM` (`LOC_CLINIC`, `ROLE_PILGRIM`) | Terjemahkan (`HEALTH_REPORT`) | Kalimat sopan pemeriksaan demam di klinik dalam ID, EN, dan Arab MSA |
| **Fingerspelling Eksplisit** | `SPELL_B SPELL_A SPELL_T SPELL_U SPELL_K` | Gabung lalu terjemahkan | Huruf disatukan menjadi `batuk` (CER `0,0000`) sebelum dirakit ke bingkai kalimat |
| **Kata Tunggal Ambigu** | `OBAT` tanpa keterangan lain (`conf >= 0,50`) | `REQUEST_CLARIFICATION` | Ditahan karena belum jelas apakah meminta obat, memberi obat, atau lokasi apotek |
| **Kata Luar Kamus (OOV)** | Token di luar 121 label *MotionGRU* aktif | `REJECT_OOV` | Terjemahan dibatalkan agar tidak menebak istilah medis secara keliru |

---

## 7. Langkah 5: Integrasi Offline di Aplikasi Flutter HajiCare

Seluruh bobot TF-IDF, koefisien regresi logistik, aturan bingkai makna, dan templat multibahasa diekspor menjadi empat aset JSON ringan (**~263 KB** total) dan dijalankan oleh empat modul Dart murni:

- **Aset JSON Produksi** ([01 - Aset Produksi Flutter](06%20-%20Integrasi%20Flutter%20HajiCare/01%20-%20Aset%20Produksi%20Flutter/)): `cams_v4_offline_weights_colab.json`, `CAMS_Token_To_ID_Mapping.json`, `CAMS_Semantic_Parser_Rules.json`, dan `CAMS_Multilingual_Templates.json`.
- **Mesin Inferensi Dart** ([03 - Implementasi Engine Dart](06%20-%20Integrasi%20Flutter%20HajiCare/03%20-%20Implementasi%20Engine%20Dart/)): `cams_nlp_engine.dart`, `cams_token_mapper.dart`, `cams_compositional_realizer.dart`, dan `cams_canonical_frames.dart` (terverifikasi bersih lewat `flutter analyze`: *No issues found*).

---

## 8. Struktur Folder Proyek

```text
hajicare-cams/
|-- 01 - Tinjauan Literatur (SLR)/      # Protokol PRISMA, data Scopus/PoP, VOSviewer & manuskrip PDF
|-- 02 - Dataset/                      # 8 tabel CSV relasional v4 Full, Data Dictionary, & validator skema
|-- 03 - Notebook Google Colab/        # Notebook utama hajicare_cams.ipynb + catatan penjelasan awam
|-- 04 - Artefak Model AI/             # Bobot model Colab, aturan Safety Gate, metadata & manifes SHA-256
|-- 05 - Hasil Eksperimen/             # Grafik & CSV evaluasi (Dataset, Intent, Ablasi, Safety, Bahasa)
|-- 06 - Integrasi Flutter HajiCare/   # 4 aset JSON produksi, kontrak I/O, kode Dart, & uji paritas
`-- 07 - Laporan dan Dokumentasi/      # 8 dokumen laporan (.docx) tersinkronisasi untuk penulisan karya ilmiah
```

---

## 9. Cara Menjalankan dan Menguji Ulang

1. **Mereproduksi Eksperimen di Google Colab:**  
   Buka [hajicare_cams.ipynb](03%20-%20Notebook%20Google%20Colab/hajicare_cams.ipynb), arahkan direktori kerja ke repositori lokal atau Google Drive Anda, lalu jalankan seluruh sel secara berurutan untuk melatih ulang model, mencetak matriks evaluasi, dan memverifikasi grafik hasil.
2. **Memeriksa Kesehatan Kode Dart Offline (Lokal):**
   ```powershell
   cd "06 - Integrasi Flutter HajiCare\03 - Implementasi Engine Dart"
   flutter pub get --offline
   flutter analyze
   ```
3. **Mengecek Integritas Aset & Paritas:**  
   Periksa kecocokan *checksum* SHA-256 pada [CAMS_Reproducibility_Manifest.json](04%20-%20Artefak%20Model%20AI/03%20-%20Konfigurasi%20dan%20Metadata%20Model/CAMS_Reproducibility_Manifest.json) (10/10 artefak tervalidasi) serta log pengujian pada folder [04 - Uji Paritas Python vs Flutter](06%20-%20Integrasi%20Flutter%20HajiCare/04%20-%20Uji%20Paritas%20Python%20vs%20Flutter/).

---

## 10. Keterbatasan yang Masih Perlu Diperbaiki

- **Belum Diuji End-to-End dengan Kamera Langsung:** Evaluasi saat ini mengukur ketahanan mesin CAMS terhadap token *gloss* bersih dan skenario uji paritas; pengujian langsung berantai dari video kamera *MotionGRU* di lapangan ibadah belum dilakukan.
- **Validasi Penilai Manusia:** Skor bahasa otomatis (BLEU-1 dan chrF) belum disertai uji keterbacaan dan kelayakan oleh komunitas Tuli Indonesia serta ahli bahasa Arab Fusha/MSA untuk konteks medis.
- **Catatan Audit SLR:** Pada arsip mentah SLR, butir pertanyaan kuesioner `Q08` tercatat tidak ditemukan dan telah dicatat secara transparan pada dokumen metodologi.
