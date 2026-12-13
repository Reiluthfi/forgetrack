# 🏋️ Gym Tracker (Offline-First)

Aplikasi pencatat latihan beban (*strength training*), kalkulator piringan barbel, serta pelacak progres tubuh berbasis **Flutter** yang dirancang **100% Offline-First** menggunakan penyimpanan lokal SQLite. Dibangun agar responsif, anti-drift saat timer berjalan di latar belakang, dan nyaman digunakan langsung di ruang gym tanpa ketergantungan koneksi internet.

> **Versi Saat Ini:** `v1.0.0-beta.1`

---

## ✨ Fitur Utama

### 1. Active Workout Tracker (`Workout`)
* **Pencatatan Set Real-Time:** Input beban (`kg`), repetisi (`reps`), jenis set (*Working*, *Warm-up*, *Drop Set*), serta kalkulasi otomatis estimasi **1RM** (rumus Epley) dan total tonase sesi.
* **Unilateral Mode (`x2`):** Toggle khusus latihan satu sisi (seperti *Dumbbell Row* atau *Single-Leg Press*) yang otomatis menggandakan volume beban untuk perhitungan tonase akurat.
* **Deteksi Personal Record (`PR`) & Pinned Notes:** Notifikasi otomatis saat memecahkan rekor angkatan baru serta catatan permanen per alat/gerakan (misalnya setelan tinggi kursi mesin).
* **Anti-Drift Rest Timer & WakeLock:** Penghitung waktu istirahat berbasis *timestamp* sistem sehingga tetap akurat meskipun layar HP dikunci atau aplikasi dipindah ke latar belakang, lengkap dengan alarm notifikasi dan penjaga layar tetap menyala (*Keep Screen On*).

### 2. Rutinitas & Superset Builder (`Templates`)
* **CRUD Template Lengkap:** Buat, ubah, atur ulang urutan gerakan, dan hapus jadwal latihan sesuai program Anda.
* **Superset Grouping (`SS1`, `SS2`, dst.):** Kelompokkan dua atau lebih gerakan dalam satu superset—*Rest Timer* otomatis hanya aktif setelah gerakan terakhir dalam grup superset selesai dicentang.
* **Quick Start:** Mulai sesi latihan langsung dari template hanya dengan satu ketukan.

### 3. Equipment & Smart Weight Calculator (`Equipment`)
* **Inventaris Alat & Tare Weight:** Kelola daftar barbel dan mesin beserta berat kosongnya (*Olympic Barbell 20 kg*, *Smith Machine 15 kg*, *Leg Press Sled 35 kg*, dll.) serta stok ketersediaan piringan beban (*plates*).
* **Kalkulator Beban 3 Mode:**
  * **Plates + Bar:** Menghitung total beban otomatis dari piringan yang dipasang di kedua sisi ditambah berat bar/mesin.
  * **Direct Input:** Input total beban secara langsung (untuk *dumbbell* atau mesin *weight stack*).
  * **Reverse Calculator:** Masukkan target total beban (misalnya `85 kg`), dan aplikasi akan menghitung kombinasi piringan optimal per sisi berdasarkan stok plate yang tersedia di gym Anda.

### 4. Target & Analitik Tubuh (`Targets & Body`)
* **Biweekly & Monthly Targets:** Tetapkan target kekuatan (*strength*), frekuensi sesi latihan, atau ukuran tubuh dalam siklus 14 hari maupun 30 hari dengan pembaruan progres otomatis.
* **Grafik Volume Mingguan (`Weekly Sets`):** Visualisasi grafik batang total *working sets* per kelompok otot (*Chest*, *Back*, *Legs*, *Shoulders*, *Arms*, *Core*) dalam 7 hari terakhir dibandingkan zona ideal hipertrofi (`10–20 sets/minggu`).
* **Body Metrics & Kalkulator BMI:** Catat berat badan (`kg`), lingkar perut/pusar (`cm`), lingkar lengan kiri/kanan (`cm`), serta perhitungan **BMI otomatis** lengkap dengan grafik tren garis (*Line Chart*).

### 5. Riwayat, Laporan & Cadangan Data (`History`)
* **Log Harian Terkelompok:** Riwayat sesi dikelompokkan berdasarkan hari dan tanggal lengkap dengan rincian set, estimasi `1RM`, dan lencana `PR`.
* **Copy-Pastable Text Log:** Salin ringkasan satu sesi, satu hari, atau seluruh riwayat latihan ke *clipboard* dalam format teks terstruktur yang siap ditempel ke WhatsApp, catatan, atau AI.
* **Export Laporan PDF:** Ekspor riwayat latihan menjadi dokumen `.pdf` rapi siap cetak atau bagikan.
* **Backup & Restore JSON:** Ekspor seluruh isi database lokal ke file `.json` dan pulihkan kapan saja saat berganti perangkat.

---

## 🛠️ Tech Stack & Arsitektur

* **Framework:** Flutter (Dart)
* **State Management:** Riverpod (`flutter_riverpod`)
* **Database Lokal:** SQLite (`sqflite`) & `shared_preferences`
* **Visualisasi Grafik:** `fl_chart`
* **Notifikasi & Background Timer:** `flutter_local_notifications` & `timezone`
* **Ekspor & Manajemen Berkas:** `pdf`, `file_picker`, `path_provider`, `intl`

---

## 📂 Struktur Proyek

```text
lib/
├── database/       # Skema SQLite, migrasi, seed data awal, & export/import JSON
├── models/         # Model data (WorkoutSession, Template, Equipment, BodyMetric, GoalTarget)
├── providers/      # State management Riverpod (ActiveSession, RestTimer, History, dll.)
├── screens/        # 5 layar utama (Workout, Templates, Targets & Body, Equipment, History)
├── services/       # Layanan native (Alarm notifikasi lokal & WakeLock layar)
├── theme/          # Konfigurasi tema gelap (Dark Mode) & palet warna aplikasi
└── widgets/        # Komponen UI modular (Smart Weight Calculator Sheet, dll.)
test/
├── core_logic_test.dart  # Unit test rumus 1RM, Reverse Plate Calculator, & BMI
└── widget_test.dart      # Widget smoke test navigasi 5 tab utama
```

---

## 🚀 Cara Menjalankan & Build APK

1. **Instal dependensi:**
   ```bash
   flutter pub get
   ```
2. **Jalankan pengujian otomatis & analisis statis:**
   ```bash
   dart analyze
   flutter test
   ```
3. **Jalankan di perangkat Android (Mode Debug):**
   ```bash
   flutter run
   ```
4. **Build APK Release siap instal:**
   ```bash
   flutter build apk --release
   ```
   File installer akan tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## 🗺️ Future Works (Rencana Pengembangan)

* [ ] **Grafik Progres Strength per Gerakan:** Visualisasi tren kenaikan beban maksimal dan estimasi *1RM* dari waktu ke waktu untuk setiap jenis gerakan.
* [ ] **Katalog Gerakan & Filter Otot Bawaan:** Pustaka gerakan lengkap dengan pencarian cepat, filter kelompok otot, dan dukungan pembuatan gerakan kustom yang tersimpan otomatis.
* [ ] **Mode Timer Interval (EMOM / AMRAP / Tabata):** Penambahan timer khusus untuk latihan *conditioning* maupun *circuit training*.
* [ ] **Kalkulator Warm-Up Sets Otomatis:** Generator bertahap (*ramp-up sets* 50%, 70%, 85%) sebelum masuk ke *working weight* utama.
* [ ] **Pencatatan RPE / RIR:** Kolom opsional *Rate of Perceived Exertion* atau *Reps in Reserve* di setiap set untuk manajemen kelelahan (*fatigue tracking*).
* [ ] **Perbandingan Foto Progres Tubuh:** Lampiran foto progres lokal yang tersimpan privat di perangkat untuk membandingkan perubahan fisik antar tanggal *check-in*.