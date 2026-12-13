# Mera — Pelacak Haid Offline-First

**Mera** adalah aplikasi Android pelacak siklus menstruasi yang **100% offline-first**, cepat, dan ramah privasi. Seluruh data siklus, gejala harian, dan pengaturan tersimpan hanya di perangkat pengguna — tanpa akun, tanpa iklan, dan tanpa server luar.

[![Download APK (Android 64-bit)](https://img.shields.io/badge/Download_APK-Mera_v1.0.0-C84B5B?style=for-the-badge&logo=android&logoColor=white)](https://github.com/TaranggaWana20051214068/mera/releases/latest/download/Mera-arm64.apk)

> **Catatan Instalasi Android:**
> 1. Unduh file **`Mera-arm64.apk`** lewat tombol di atas (untuk mayoritas HP Android modern 64-bit).
> 2. Buka file dari aplikasi **File Manager / Downloads** di HP.
> 3. Jika diminta, aktifkan izin **Install aplikasi tidak dikenal** (*Install unknown apps*).
> 4. Jika muncul peringatan Play Protect (karena belum terdaftar di Play Store), ketuk **Detail lainnya → Tetap install**.
>
> *(Mencari versi lain atau catatan rilis? Lihat halaman [GitHub Releases](https://github.com/TaranggaWana20051214068/mera/releases).)*

---

## Fitur Utama

- **Beranda & Prediksi Siklus**
  - Ring progress siklus harian, fase saat ini (*Menstruasi, Folikuler, Ovulasi, Luteal, Telat*), prediksi haid berikutnya, dan jendela masa subur.
  - Aksi cepat **Mulai / Selesai Haid** dan **Catat Gejala** harian (aliran darah, gejala, catatan).
- **Rule-Based Insight Engine (Offline & Berbasis Literatur Medis)**
  - Umpan balik otomatis berdasarkan kombinasi fase siklus, intensitas aliran, gejala harian, dan riwayat pola pribadi — dilengkapi referensi literatur medis (*FIGO 2018, ACOG, WHO, CDC, NIH/StatPearls, Endocrine Society, NHS*).
  - Alur interaktif **Cek Telat Haid** jika terlambat ≥ 2 hari.
- **Kalender Interaktif**
  - Indikator warna berbeda untuk Haid Aktual, Prediksi Haid, Masa Subur, Ovulasi, serta dot indikator tanggal bergejala.
  - Detail tanggal langsung di bawah kalender lengkap dengan chip gejala & aliran.
- **Statistik & Riwayat**
  - Rata-rata panjang siklus & durasi haid, grafik batang tren 6 siklus terakhir (`fl_chart`), dan daftar riwayat (tambah/ubah/hapus).
- **Privasi, Notifikasi & Backup**
  - **Kunci Aplikasi** dengan sidik jari / PIN (`local_auth`).
  - **Pengingat Haid (H-1 s/d H-5)**, **Pengingat Masa Subur**, serta opsi **Samarkan Teks Notifikasi** di layar kunci.
  - **Simpan Backup (JSON)** langsung ke penyimpanan HP, **Bagikan**, **Import dengan validasi & konfirmasi timpa**, dan **Hapus Semua Data**.
  - Mendukung **Tema Sistem (default), Terang, dan Gelap** (Material 3).

---

## Tech Stack

- **Framework**: Flutter (Material 3, Bahasa Indonesia `id_ID`)
- **State Management**: `flutter_riverpod`
- **Local Storage**: `hive_ce` & `hive_ce_flutter` (+ `hive_ce_generator`)
- **UI & Charts**: `table_calendar`, `fl_chart`
- **Notifikasi & Keamanan**: `flutter_local_notifications`, `timezone`, `local_auth`
- **Backup & Utilitas**: `file_picker`, `share_plus`, `path_provider`, `uuid`, `intl`

---

## Menjalankan Proyek (Developer)

### Prasyarat
- Flutter SDK (`stable`)
- Android SDK 36 & JDK 17+

### Langkah Setup
```bash
git clone git@github.com:TaranggaWana20051214068/mera.git
cd mera
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter run
```

### Build Release APK
1. Buat keystore (sekali saja):
   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Buat `android/key.properties` (otomatis diabaikan oleh `.gitignore`):
   ```properties
   storePassword=PASSWORD_KAMU
   keyPassword=PASSWORD_KAMU
   keyAlias=upload
   storeFile=../upload-keystore.jks
   ```
3. Build APK:
   ```bash
   flutter build apk --release --split-per-abi
   ```

### Build untuk iOS (macOS + Xcode)
1. Clone repo di macOS lalu jalankan:
   ```bash
   flutter pub get
   cd ios && pod install && cd ..
   ```
2. Buka `ios/Runner.xcworkspace` di **Xcode**, pilih **Runner → Signing & Capabilities**, lalu pilih **Team** (Apple ID / Apple Developer) dan ubah *Bundle Identifier* jika perlu.
3. Jalankan ke iPhone via `flutter run --release` atau arsipkan untuk TestFlight/App Store via `flutter build ipa`.

---

## Disclaimer Medis
Informasi, prediksi, dan insight di dalam aplikasi Mera bersifat edukatif dan **bukan diagnosis medis**. Konsultasikan dengan dokter atau bidan bila mengalami keluhan berat atau tidak biasa.
