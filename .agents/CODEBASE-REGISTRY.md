# Katalog & Indeks Kode Terpusat (Codebase Registry — CAMS HajiCare)

> **PANDUAN HEMAT TOKEN UNTUK AI AGENT (MANDATORY WRITE-THROUGH INDEX):**
> 1. Baca file ini sebelum membuat atau memodifikasi skrip, artefak model, atau integrasi Dart/Flutter.
> 2. Perbarui baris tabel terkait pada giliran yang sama setiap kali ada perubahan struktur atau signature.

---

## 1. Artefak Model & Konfigurasi (`04 - Artefak Model AI`)

| Nama Artefak | Lokasi File (`Path`) | Format / Signature Utama | Kegunaan Singkat (1 Kalimat) |
| :--- | :--- | :--- | :--- |
| `cams_v4_offline_weights_colab.json` | `04 - Artefak Model AI/01 - Model Klasifikasi Colab/cams_v4_offline_weights_colab.json` | JSON `{ngram_range:[1,2], classes[10], vocabulary[993], idf, coef, intercept, safety_gate_threshold:0.3}` | Bobot model Logistic Regression C3 produksi yang dijalankan offline di Flutter HajiCare. |
| `cams_v4_best_model_colab.joblib` | `04 - Artefak Model AI/01 - Model Klasifikasi Colab/cams_v4_best_model_colab.joblib` | Joblib `{pipeline, model_name, labels}` | Pipeline Calibrated Linear SVM C3 terbaik pada validation split dari Colab. |
| `CAMS_Semantic_Parser_Rules.json` | `04 - Artefak Model AI/02 - Aturan Parser, Template, dan Safety Gate/CAMS_Semantic_Parser_Rules.json` | JSON `{speakers, states, actions, objects, locations, actors, interrogatives, social, urgency, polarity}` | Kamus aturan ekstraksi slot semantik dari konsep kanonik gloss. |
| `CAMS_Multilingual_Templates.json` | `04 - Artefak Model AI/02 - Aturan Parser, Template, dan Safety Gate/CAMS_Multilingual_Templates.json` | JSON `{speaker, states, actions, objects, locations, actors, social}` -> `[id, en, ar_msa]` | Kamus frasa realisasi tiga bahasa bebas context-leakage. |
| `CAMS_Safety_Config.json` | `04 - Artefak Model AI/02 - Aturan Parser, Template, dan Safety Gate/CAMS_Safety_Config.json` | JSON `{intent_confidence_threshold:0.3, min_camera_confidence:0.5, ...}` | Konfigurasi ambang keamanan dan kebijakan OOV/klarifikasi. |
| `CAMS_Token_To_ID_Mapping.json` | `04 - Artefak Model AI/03 - Konfigurasi dan Metadata Model/CAMS_Token_To_ID_Mapping.json` | JSON `121 entries ("BISINDO::..." / "SIBI::...")` | Peta normalisasi 121 label resmi MotionGRU ke ID token dan konsep kanonik. |

---

## 2. Implementasi Engine Dart (`06 - Integrasi Flutter HajiCare/03 - Implementasi Engine Dart`)

| Nama Class / Modul | Lokasi File (`Path`) | Signature Utama (`Method -> Return`) | Kegunaan Singkat (1 Kalimat) |
| :--- | :--- | :--- | :--- |
| `CamsNlpEngine` | `06 - Integrasi Flutter HajiCare/03 - Implementasi Engine Dart/cams_nlp_engine.dart` | `ensureLoaded() -> Future<void>`, `translate({glossTokens, location, interlocutorRole, minCameraConf, mode}) -> CamsResult` | Mesin inferensi offline utama di HajiCare (normalisasi, TF-IDF 1-2, Softmax LR, Safety Gate, realizer). |
| `CamsTokenMapper` | `06 - Integrasi Flutter HajiCare/03 - Implementasi Engine Dart/cams_token_mapper.dart` | `loadFromJsonMap(map)`, `analyzeSequence(List<String>) -> CamsTokenNormalizationResult` | Memetakan gloss BISINDO/SIBI, mendeteksi OOV, dan menggabungkan rangkaian huruf fingerspelling. |
| `CamsCompositionalRealizer` | `06 - Integrasi Flutter HajiCare/03 - Implementasi Engine Dart/cams_compositional_realizer.dart` | `loadFromJsonMaps({rulesMap, templatesMap})`, `realize({intent, canonicalConceptIds, fingerspelledNames})` | Mengekstrak slot semantik dan menyusun kalimat ID, EN, dan AR tanpa kebocoran konteks. |
| `CamsCanonicalFrameResolver` | `06 - Integrasi Flutter HajiCare/03 - Implementasi Engine Dart/cams_canonical_frames.dart` | `buildClarifications({normalizedTokens, location, role, topIntent}) -> List<CamsClarificationOption>` | Menyediakan enum keputusan/konteks serta opsi klarifikasi saat input ambigu. |

---

## 3. Notebook & Data Utama

| Nama Berkas | Lokasi File (`Path`) | Struktur Utama | Kegunaan Singkat (1 Kalimat) |
| :--- | :--- | :--- | :--- |
| `HajiCare_CAMS_v4_Colab_AutoSave_Drive.ipynb` | `03 - Notebook Google Colab/HajiCare_CAMS_v4_Colab_AutoSave_Drive.ipynb` | 15 cells (Tahap 1-6 + form interaktif) | Notebook Colab utama untuk pelatihan, evaluasi C0-C3, visualisasi, dan ekspor bobot JSON. |
| `CAMS_Utterances_v4.csv` | `02 - Dataset/03 - Kalimat dan Token Komposisional/CAMS_Utterances_v4.csv` | 1.321 baris x 21 kolom | Tabel induk kalimat gloss v4 Full beserta split bebas kebocoran. |
