# Naskah Presentasi Kelas: HajiCare-CAMS

- **File Slide Terkait:** [CAMS_HajiCare.pptx](CAMS_HajiCare.pptx)
- **Penyaji:** Fadli Hifziansyah (NIM `241730042`)
- **Pembimbing:** M. Iman Wahyudi, M.Kom.
- **Estimasi Durasi:** 8–10 menit (sekitar 40–50 detik per slide)

---

### Slide 1: Pembukaan (Sampul)

> "Assalamu'alaikum warahmatullahi wabarakatuh. Selamat pagi/siang Bapak dosen dan teman-teman semua. Perkenalkan, nama saya **Fadli Hifziansyah** dengan NIM **241730042**, di bawah bimbingan Bapak **M. Iman Wahyudi, M.Kom.**
>
> Hari ini saya ingin mempresentasikan penelitian NLP saya yang berjudul **HajiCare-CAMS**. Secara singkat, riset ini membahas bagaimana cara mengubah potongan kata hasil pembacaan kamera bahasa isyarat menjadi kalimat sopan dalam **tiga bahasa** (Indonesia, Inggris, dan Arab), dan semuanya berjalan **100% offline** di ponsel jemaah haji."

---

### Slide 2: Masalah di Lapangan (Kenapa CAMS Dibutuhkan?)

> "Biar gampang kebayang, coba lihat perbandingan di slide ini. Di aplikasi HajiCare, sebenarnya sudah ada kamera pendeteksi gerakan tangan bernama *MotionGRU* untuk bahasa isyarat **BISINDO** dan **SIBI**.
>
> Masalahnya, keluaran dari kamera itu baru berupa potongan kata baku yang disebut **teks gloss**. Misalnya, jemaah lagi sakit di klinik, kamera cuma menangkap tiga kata patah-patah: **`SAYA` + `SAKIT` + `DEMAM`**. Kalau kalimat kaku seperti ini langsung ditunjukkan ke dokter di Arab Saudi, rawan sekali bikin salah paham. Apalagi kalau jemaah cuma mengisyaratkan satu kata seperti **`OBAT`**: dokter tidak tahu apakah dia mau minta obat, cari apotek, atau sudah minum obat.
>
> Nah, di sinilah **CAMS** bekerja. CAMS membaca potongan kata tadi plus konteks situasinya (misalnya lokasinya di klinik, penuturnya jemaah), lalu merangkainya otomatis menjadi kalimat sopan dalam tiga bahasa sekaligus (Indonesia, Inggris, dan Arab Fusha). Dan yang paling penting, semua berjalan **tanpa internet**, karena sinyal di sekitar Masjidil Haram atau Mina sering penuh dan putus-putus."

---

### Slide 3: Landasan Ilmiah (SLR PRISMA 2020)

> "Sebelum langsung bikin kode, saya melakukan tinjauan literatur sistematis (*SLR*) pakai protokol **PRISMA 2020** untuk melihat penelitian orang lain di tahun **2023 sampai 2026**.
>
> Awalnya saya mengumpulkan **1.655 artikel mentah** dari basis data ilmiah. Setelah duplikat, artikel yang ditarik, dan artikel di luar topik dibuang, tersisa **81 studi primer** (28 studi inti dan 53 pendukung) dengan total **91 referensi terverifikasi** serta skor kualitas rata-rata **5,12 dari 6,00**.
>
> Dari puluhan jurnal itu, ada dua temuan besar. Pertama, penelitian Becerril-C. tahun 2026 menunjukkan sistem yang akurasinya **99,14%** pada satu kata bisa anjlok jadi **45,45%** saat kata-kata dirangkai jadi kalimat panjang. Kedua, penelitian yang memakai AI generatif besar seperti LLM (contohnya Suhartono 2026) memang kalimatnya luwes, tetapi butuh internet dan punya risiko **halusinasi**, yaitu mengarang atau mengubah gejala medis pasien."

---

### Slide 4: Enam Celah Riset & Kebaruan CAMS

> "Dari hasil baca literatur tadi, ketemu **6 celah utama** yang belum terpecahkan sekaligus, dan semuanya saya jawab lewat CAMS:
> 1. **GAP-01:** Riset lama memisahkan BISINDO dan SIBI. CAMS menyatukan **121 label kamera** (49 BISINDO + 72 SIBI) menjadi **85 konsep makna** yang seragam.
> 2. **GAP-02:** Riset lama kesulitan di kalimat panjang. CAMS merakit kalimat **1 sampai 10 kata** lewat 10 kerangka makna (*Semantic Frame*).
> 3. **GAP-03:** Riset lama mengabaikan situasi. CAMS menyertakan tag konteks ringan berupa lokasi dan lawan bicara.
> 4. **GAP-04:** Belum ada yang langsung menerjemahkan ke 3 bahasa ibadah sekaligus. CAMS mencetak ID, EN, dan Arab MSA dengan **0% kebocoran konteks**.
> 5. **GAP-05:** LLM rawan salah info medis. CAMS memakai **Safety Gate** pengaman agar sistem tidak asal menebak.
> 6. **GAP-06:** Model berat butuh server *cloud*. CAMS ukurannya cuma **256,6 kilobyte** dan jalan di HP biasa dalam hitungan di bawah **0,05 milidetik**."

---

### Slide 5: Membangun Dataset Tersusun (v4 Full)

> "Karena belum ada dataset kalimat *gloss* SIBI dan BISINDO khusus urusan ibadah haji, saya menyusun dataset sendiri versi 4 Full yang terdiri dari **1.321 ujaran unik**.
>
> Datanya tidak saya tumpuk di satu file saja, melainkan dipisah rapi ke dalam **8 tabel CSV** (total **17.932 baris**), mulai dari kamus label, pecahan urutan kata, varian konteks, sampai target terjemahan tiga bahasa.
>
> Hal yang paling saya jaga di sini adalah **0% kebocoran pola**. Saat membagi data menjadi **898 data latih**, **177 validasi**, **216 data uji**, dan **30 uji tantangan**, pemisahannya dikunci berdasarkan kelompok pola kalimat (`pattern_family_id`). Jadi, soal yang keluar saat ujian benar-benar pola baru yang belum pernah dihafal model saat latihan."

---

### Slide 6: Kenapa Pemrosesan Awalnya Beda dari Teks Biasa?

> "Mungkin teman-teman bertanya, kenapa teks *gloss* ini tidak dipotong pakai spasi biasa seperti teks berita? Di slide ini ada tiga alasannya.
>
> Pertama, **kanonisasi frasa dan dialek**. Kalau dipotong pakai spasi biasa, isyarat utuh `'Apa Kabar'` bakal pecah jadi `'Apa'` dan `'Kabar'`, sehingga maknanya rusak. Jadi CAMS menjaganya tetap satu kesatuan, sekaligus menyatukan kata campuran BISINDO dan SIBI.
>
> Kedua, **ejaan jari A sampai Z (*fingerspelling*)**. Nama jemaah seperti `'F A D L I'` atau nomor tenda tidak mungkin masuk semua ke kamus 85 kata. Modul ejaan jari CAMS menggabungkan huruf berurutan tadi menjadi kata utuh dengan akurasi **100%** pada 26 kasus ejaan jelas, sementara 4 kasus huruf rapat tanpa batas sengaja ditahan agar sistem tidak salah mengeja nama orang.
>
> Ketiga, **pemisahan konteks C0 sampai C3**. Kalimat pendek `'AKU + BANTU'` diuji dalam 4 kondisi (tanpa konteks, pakai lokasi saja, pakai lawan bicara saja, sampai konteks lengkap) supaya kita bisa mengukur seberapa besar konteks membantu memahami niat jemaah."

---

### Slide 7: Arsitektur & Kenapa Tidak Pakai LLM / ChatGPT?

> "Ini gambaran alur kerja mesin CAMS di dalam aplikasi Flutter, ada 5 langkah sederhana dari kiri ke kanan: input kamera masuk, dinormalisasi ke 85 konsep, dibobotkan pakai **TF-IDF (993 fitur)** lalu ditebak niatnya oleh **Regresi Logistik** ke 10 kategori niat, dicek oleh **Safety Gate**, lalu dirakit menjadi kalimat 3 bahasa.
>
> Pertanyaan yang paling sering muncul biasanya: *'Kenapa tidak pakai ChatGPT atau LLM saja?'*
>
> Jawabannya ada dua. Pertama, masukan kamera bukan karangan bebas yang kosakatanya tak terbatas, melainkan hanya **85 konsep baku**. Jadi teknik ringan **TF-IDF Unigram+Bigram** (melihat kata tunggal sekaligus pasangan dua kata seperti `SAKIT + KEPALA`) sudah sangat kuat dan ukurannya cuma **256,6 KB**, sehingga bisa jalan di HP tanpa internet. Kedua, **Regresi Logistik** mengeluarkan nilai probabilitas yang jujur secara langsung dan rumusnya cukup perkalian angka biasa, jadi mudah disalin persis ke bahasa Dart di Flutter tanpa risiko halusinasi."

---

### Slide 8: Hasil Eksperimen di Google Colab

> "Sekarang kita lihat bukti hasil eksperimennya di Google Colab pada **216 data uji**. Saya mengadu dua model ringan, yaitu **Regresi Logistik** dan **Linear SVM**, di empat tingkat konteks dari **C0** sampai **C3**.
>
> Hasilnya, model yang terpilih untuk dipasang ke aplikasi adalah **Regresi Logistik C3** (memakai lokasi + peran lengkap dengan fitur Unigram+Bigram). Model ini meraih **akurasi uji 93,06%** dan **Macro F1 0,9324**, dengan kecepatan luar biasa cepat: **0,0262 milidetik** per kalimat. Dari 216 data uji, model ini cuma salah 15 kali, lebih sedikit dari SVM yang salah 17 kali.
>
> Selain itu, penggunaan pasangan kata *Bigram* terbukti penting. Kalau cuma pakai satu kata (*Unigram*), skornya turun ke kisaran `0,90-0,91`, tetapi dengan *Bigram*, kalimat panjang 4 sampai 10 kata tetap stabil di angka **0,9313**."

---

### Slide 9: Analisis Kelas & Evaluasi Lanjutan

> "Selain menebak niat kalimat, saya menguji lima hal tambahan yang diringkas di tabel sebelah kanan:
> - Pada kalimat **campuran BISINDO dan SIBI** (`117` sampel), akurasi Regresi Logistik justru tinggi di **94,87%**.
> - Pada **keutuhan komponen makna** (*Slot F1*), sistem mencapai **99,74%** di data uji dan tetap **99,51%** pada 12 pola kalimat yang benar-benar baru (*holdout*), dengan akurasi niat holdout **75,00%**.
> - Pada **ejaan jari**, 100% berhasil baik di mode eksplisit maupun penahanan mode rapat.
> - Pada kualitas **3 bahasa** (Indonesia, Inggris, Arab MSA), skor BLEU-1 dan chrF tercatat konsisten dan **0% kebocoran konteks**.
>
> Kalau melihat *confusion matrix* di kiri, kelas pertanyaan transportasi meraih nilai sempurna **1,00**. Sisa kekeliruan paling banyak ada di antara kelas penginapan (*Accommodation*) dan fasilitas ibadah (*Worship Facility*), karena keduanya sama-sama sering memakai kata harian seperti `'mandi'` dan `'duduk'`."

---

### Slide 10: Keamanan Klinis (Safety Gate) & Kesiapan Flutter

> "Bagian ini yang paling penting untuk aplikasi kesehatan. Di uji keamanan **Safety Gate**, dari **18 kalimat ambigu** dan **15 kata di luar kamus (OOV)**, **100%** berhasil ditahan dengan aman, artinya **0% terjemahan berbahaya**.
>
> Contohnya di tabel bawah: kalau jemaah mengisyaratkan **`SAYA SAKIT DEMAM`** dengan skor yakin di atas ambang batas (`0,30`), sistem langsung menerjemahkan. Tapi kalau cuma masuk kata **`OBAT`** tanpa keterangan, sistem tidak menebak, melainkan memunculkan pilihan klarifikasi di layar. Begitu juga kalau kamera kurang jelas (`< 0,50`) atau kata di luar kamus, sistem meminta jemaah mengulang isyaratnya.
>
> Seluruh model juga sudah saya ekspor menjadi **4 file JSON** dengan total ukuran hanya **256,6 KB** dan dijalankan oleh kode Dart di Flutter. Saat dites perbandingan hitungannya antara Python Colab dan Dart Flutter pada 10 skenario, hasilnya **10 dari 10 lulus identik** (selisih angka kurang dari $10^{-12}$) dan kode Dart-nya bersih tanpa satu pun error."

---

### Slide 11: Kejujuran Ilmiah & Keterbatasan Riset

> "Agar penelitian ini tetap objektif, saya tidak cuma menampilkan kelebihannya, tapi juga mencatat keterbatasannya secara jujur.
>
> Di sisi kiri, hal yang sudah terbukti tuntas adalah pembagian data bebas bocor sehingga angka **93,06%** itu realistis (bukan klaim 100% semu), seluruh 10 berkas utama sudah dikunci sidik jari digitalnya (*SHA-256*), dan kode Dart siap pakai.
>
> Di sisi kanan, ada pekerjaan lanjutan yang perlu dilakukan berikutnya: pertama, mesin CAMS saat ini baru diuji pada teks *gloss* bersih, jadi langkah selanjutnya adalah **uji berantai langsung bersama kamera MotionGRU di ponsel fisik**. Kedua, skor bahasa otomatis perlu dilengkapi **penilaian langsung dari komunitas teman Tuli Indonesia dan ahli bahasa Arab Fusha**. Ketiga, menambah contoh frasa pembeda untuk kata `'mandi'` dan `'duduk'` agar kelas penginapan dan fasilitas ibadah makin akurat."

---

### Slide 12: Kesimpulan & Penutup

> "Sebagai penutup, penelitian **HajiCare-CAMS** berhasil menjembatani celah antara riset bahasa isyarat di atas kertas dengan kebutuhan nyata jemaah Tuli di lapangan:
> 1. Berangkat dari audit ketat **81 studi primer PRISMA 2020** untuk menjawab 6 celah riset.
> 2. Menghasilkan dataset terstruktur **1.321 ujaran** dan model **Regresi Logistik C3** dengan akurasi uji **93,06%** serta kecepatan **0,0262 milidetik**.
> 3. Dilengkapi **Safety Gate 100% aman** dan siap jalan **100% offline** di Flutter dengan ukuran hanya **256,6 KB** serta paritas hitungan **10/10 lulus**.
>
> Sekian presentasi dari saya. Terima kasih atas perhatian Bapak dosen dan teman-teman semua. Jika ada pertanyaan atau masukan, saya persilakan. Wassalamu'alaikum warahmatullahi wabarakatuh."

---

### Bonus: Jawaban Cepat Sesi Tanya Jawab (Q&A)

1. **Tanya:** *"Kenapa tidak pakai ChatGPT / Gemini / LLM saja biar kalimatnya lebih luwes?"*  
   **Jawab:** "Ada dua alasan utama: di area Masjidil Haram dan Mina, sinyal internet sering tidak stabil sehingga aplikasi wajib jalan **100% offline** di HP biasa. Kedua, LLM punya sifat generatif yang bisa mengarang atau mengubah gejala medis (*halusinasi*). Di konteks kesehatan, kalimat yang baku tapi 100% akurat dan aman jauh lebih penting daripada kalimat puitis yang berisiko salah arti."

2. **Tanya:** *"Kenapa akurasinya 93,06%, bukan 99% atau 100%?"*  
   **Jawab:** "Justru angka 93,06% itu tanda bahwa pengujiannya jujur dan tidak bocor. Saya memisahkan data latih dan data uji berdasarkan kelompok pola kalimat (`pattern_family_id`), sehingga model benar-benar diuji pada variasi kalimat baru. Sisa 7% kekeliruan pun sudah terpetakan jelas, utamanya karena kata seperti `'mandi'` dan `'duduk'` bisa muncul di konteks hotel maupun tempat wudu."

3. **Tanya:** *"Apa bedanya penelitian kamu dengan penelitian bahasa isyarat yang pakai kamera?"*  
   **Jawab:** "Penelitian kamera fokus membaca **gerakan tangan menjadi kata mentah** (*Sign Recognition*). Penelitian saya berada tepat satu langkah setelahnya, yaitu di bagian **NLP (*Gloss-to-Text*)**: bagaimana mengubah potongan kata kaku dari kamera BISINDO dan SIBI tadi menjadi kalimat utuh yang sopan, sadar konteks lokasi, aman secara medis, dan tampil dalam 3 bahasa sekaligus."
