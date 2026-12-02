|  | Pemrograman Mobile |
|--|--|
| NIM | 244107020109 |
| Nama | Aisya Aswy Nur Aidha |
| Kelas | TI - 3H |

# **WEEK 14 — Deployment dan Monitoring**

> **Referensi Codelab**: [#14 Minggu 14 – Deployment dan Monitoring](https://jti-polinema.github.io/flutter-codelab/14-minggu-14-deployment-monitoring/index.html#0)  
> **Laporan Rilis Detail**: [docs/release_report.md](docs/release_report.md)

---

## 1. Tujuan Pembelajaran

Setelah menyelesaikan praktikum Minggu 14 ini, mahasiswa diharapkan mampu:
- Menjelaskan alur rilis aplikasi Flutter dari kandidat *Continuous Integration* (CI) ke rilis beta (*internal testing* / distribusi privat) hingga keputusan lanjut atau tahan rilis.
- Menyiapkan kandidat rilis (`version` dan `build number` pada `pubspec.yaml`, commit referensi, dan artefak **AAB**/**APK** release).
- Mendistribusikan build uji melalui **Google Play Console (Internal Testing)** atau jalur alternatif privat (**Firebase App Distribution**).
- Mengintegrasikan **Firebase Crashlytics** dan **Firebase Analytics** ke dalam aplikasi `campus_notify` dengan penanganan error fatal/non-fatal dan pencatatan event non-sensitif.
- Melakukan verifikasi telemetry, triage masalah, penyamaran log sensitif sebelum analisis AI, serta menyusun laporan rilis (`docs/release_report.md`).

---

## 2. Alur Rilis Beta & Strategi Distribusi

### 2.1. Alur Dari CI ke Rilis Beta
1. Memastikan kandidat commit lulus pemeriksaan pra-rilis (`dart format`, `flutter analyze --fatal-infos`, dan `flutter test`).
2. Menaikkan nomor versi & build number pada `campus_notify/pubspec.yaml` (`1.3.0+1` → **`1.4.0+2`**).
3. Mengompilasi artefak rilis (`flutter build appbundle --release` untuk Play Console, serta `flutter build apk --release` jika memakai Firebase App Distribution).
4. Mengunggah build ke track **Internal Testing** (atau Firebase App Distribution) dan mengundang tester internal terbatas.
5. Mengumpulkan laporan tester, crash report (Crashlytics), serta sinyal penggunaan event non-sensitif (Analytics) sebelum memutuskan memperluas distribusi atau menahan rilis (*hold/rollback*).

### 2.2. Track Pengujian & Keterbatasan Alternatif
- **Jalur Utama (Google Play Console — Internal Testing)**: Membutuhkan akun Google Play Developer Console dan upload signing keystore produksi (`.jks` + `key.properties` yang disimpan di luar Git).
- **Jalur Alternatif (Firebase App Distribution)**: Digunakan apabila akun Play Console tidak tersedia. Mendukung distribusi APK privat ke daftar email tester terverifikasi dengan catatan rilis terlampir.

---

## 3. Implementasi pada Project `campus_notify`

### 3.1. Perubahan Kandidat Rilis & Dependensi
- **`campus_notify/pubspec.yaml`**:
  - Versi dinaikkan menjadi `version: 1.4.0+2`.
  - Menambahkan `firebase_crashlytics: ^5.4.1` dan `firebase_analytics: ^12.6.1` (terhubung ke project Firebase `campus-notify-62282` melalui `android/app/google-services.json`).
- **Konfigurasi Gradle Android**:
  - `android/build.gradle.kts`: Menambahkan plugin `id("com.google.firebase.crashlytics") version "3.0.6" apply false`.
  - `android/app/build.gradle.kts`: Mengaktifkan plugin `id("com.google.firebase.crashlytics")`.

### 3.2. Pengumpulan Crash & Event Analytics Non-Sensitif
1. **Penanganan Error Fatal Global (`campus_notify/lib/main.dart`)**:
   Setelah `await Firebase.initializeApp()`, error Flutter framework dan error platform asinkron langsung diteruskan ke Crashlytics:
   ```dart
   FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
   PlatformDispatcher.instance.onError = (error, stack) {
     FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
     return true;
   };
   ```
2. **Layanan Telemetry & Sanitasi PII (`campus_notify/lib/core/monitoring/telemetry_service.dart`)**:
   - Menyelaraskan pengiriman event Analytics & Crashlytics melalui `telemetryServiceProvider` (aman terhadap widget test ketika Firebase native tidak aktif).
   - Secara otomatis memfilter kunci sensitif (`token`, `password`, `email`, `authorization`, `secret`, `uid`, `cookie`) dan menyamarkan pola email/Bearer token/query token sebelum dicatat.
3. **Pemicu Event & Diagnostik Telemetry (`HomePage` & `AnnouncementPage`)**:
   - `AnnouncementPage`: Mengirim event non-sensitif `announcement_viewed` (`screen_name`, `announcement_id`).
   - `HomePage` (tombol ikon monitoring pada AppBar): Menyediakan dialog **Monitoring & Telemetry (Beta)** khusus perangkat uji untuk mengirim event `beta_feedback_sent`, mengirim error **non-fatal** simulasi ke Crashlytics, atau menguji *fatal crash* pada perangkat uji.

---

## 4. Hasil Verifikasi Pra-Rilis Lokal

| Pemeriksaan | Perintah Eksekusi | Status | Keterangan |
|---|---|---|---|
| **Format Kode** | `dart format --output=none --set-exit-if-changed .` | **LULUS (Code 0)** | 56 berkas Dart terformat rapi (`0 changed`). |
| **Analisis Statis** | `flutter analyze --fatal-infos` | **LULUS (Code 0)** | *No issues found!* (0 error, 0 warning, 0 info). |
| **Pengujian Otomatis** | `flutter test` | **LULUS (Code 0)** | **55/55 pengujian lulus** (mencakup 4 unit test baru pada `test/telemetry_service_test.dart` untuk sanitasi PII dan telemetry). |
| **Build Rilis AAB/APK** | `flutter build appbundle --release` / `flutter build apk --release` | **LULUS (Code 0)** | Terbentuk `app-release.aab` (`52.2 MB`) dan `app-release.apk` (`52.4 MB`) untuk distribusi beta. |

---

## 5. Jawaban Pertanyaan Refleksi

Sesuai arahan Codelab Bagian 7:

### 1. Bukti apa yang diperlukan sebelum memperluas distribusi beta?
> **Jawaban**:
> Sebelum memperluas distribusi beta ke kelompok pengguna yang lebih luas (seperti *Closed Testing* / *Open Testing* / *Production*), diperlukan bukti objektif berikut:
> - **Bukti Kualitas Build & Commit**: Commit referensi tercatat jelas, versi/build number naik (`1.4.0+2`), serta lulus `flutter analyze --fatal-infos` dan seluruh pengujian otomatis (`flutter test`).
> - **Bukti Instalasi & Uji Perangkat Nyata**: Bukti instalasi AAB/APK melalui track internal oleh tester beserta model perangkat, versi Android/OS, dan verifikasi alur utama aplikasi (login, daftar pengumuman, detail pengumuman, catatan, AI chat).
> - **Bukti Telemetry Aktif**: Terverifikasinya pengiriman event Analytics non-sensitif (misal `beta_feedback_sent`) dan pelaporan error/crash pada dashboard Firebase Crashlytics dengan versi aplikasi yang sesuai serta tanpa kebocoran data pribadi/kredensial.

### 2. Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?
> **Jawaban**:
> Keputusan melanjutkan (*proceed*) atau menahan (*hold/rollback*) rilis didasarkan pada hasil triage metrik Crashlytics dan laporan tester:
> - **Menahan / Menghentikan Rilis (*Hold / Rollback*)**: Jika ditemukan crash berulang pada alur utama (*startup*, *login*, navigasi inti), penurunan signifikan pada metrik *crash-free users/sessions*, isu keamanan/kebocoran data sensitif, atau bug kritis yang dapat direproduksi pada perangkat target. Catat alasan penahanan, bukti stack trace, penanggung jawab perbaikan, dan target versi perbaikan (misalnya `1.4.1+3`).
> - **Melanjutkan Rilis (*Proceed*)**: Jika seluruh skenario alur utama berjalan normal pada perangkat uji, tidak ada crash baru berdampak tinggi/fatal yang belum tertangani, serta data telemetry terkonfirmasi bersih dari data pribadi.

### 3. Data apa yang tidak perlu dikirim ke layanan monitoring?
> **Jawaban**:
> Data yang **dilarang/tidak perlu dikirim** ke Firebase Analytics, Crashlytics, maupun ke asisten AI saat menganalisis log adalah:
> - **Data Pribadi Pengguna (*Personally Identifiable Information / PII*)**: Nama lengkap, NIM, alamat email pribadi, nomor telepon, dan ID pengguna mentah.
> - **Kredensial & Rahasia Keamanan**: Password, access/refresh token JWT, *Authorization Bearer header*, *API Key*, cookie sesi, dan *signing keystore password*.
> - **Konten Sensitif & URL Privat**: Isi formulir rahasia, isi pesan/catatan pribadi pengguna, serta URL internal beserta query parameter rahasia (`?token=...`, `?key=...`).

---

## 6. Bukti Tangkapan Layar (*Screenshots*)

> **Catatan**: Seluruh bukti tangkapan layar pelaksanaan Minggu 14 (build lokal, distribusi privat Firebase App Distribution, uji perangkat, dashboard Crashlytics, dan Realtime Analytics) telah tersedia pada folder `screenshots/`.

| No | Keterangan Tangkapan Layar | Berkas Gambar | Status |
|---|---|---|---|
| 1 | Hasil verifikasi lokal & build AAB/APK release di terminal | `screenshots/release_build_local.png` | **Tersedia** |
| 2 | Bukti unggah rilis ke Firebase App Distribution (`1.4.0 (2)`, email disamarkan) | `screenshots/distribution_release.png` | **Tersedia** |
| 3 | Tampilan dialog Monitoring & Telemetry pada aplikasi di perangkat uji | `screenshots/app_telemetry_test.png` | **Tersedia** |
| 4 | Dashboard Firebase Crashlytics menampilkan issue pada versi `1.4.0` | `screenshots/crashlytics_dashboard.png` | **Tersedia** |
| 5 | Dashboard Firebase Analytics Realtime menampilkan event `beta_feedback_sent` | `screenshots/analytics_dashboard.png` | **Tersedia** |

### Screenshot 1: Build Kandidat Rilis & Verifikasi Lokal
![Release Build Local](screenshots/release_build_local.png)

### Screenshot 2: Distribusi Pengujian Internal (Play Console / Firebase App Distribution)
![Internal Distribution](screenshots/distribution_release.png)

### Screenshot 3: Uji Telemetry pada Perangkat Uji
![App Telemetry Test](screenshots/app_telemetry_test.png)

### Screenshot 4: Dashboard Firebase Crashlytics
![Firebase Crashlytics Dashboard](screenshots/crashlytics_dashboard.png)

### Screenshot 5: Dashboard Firebase Analytics
![Firebase Analytics Dashboard](screenshots/analytics_dashboard.png)
