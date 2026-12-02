# Laporan Rilis Beta & Monitoring (`release_report.md`)

**Aplikasi:** `campus_notify` (Kampus Notify)  
**Versi Kandidat Rilis:** `1.4.0+2` (Version Name `1.4.0`, Build Number `2`)  
**ID Proyek Firebase:** `campus-notify-62282` (`com.example.campus_notify`)  
**Penanggung Jawab:** Aisya Aswy Nur Aidha (NIM `244107020109`, TI - 3H)  
**Status Rilis:** **HOLD (Tahan Perluasan Distribusi Beta)** — Kandidat `1.4.0+2` berhasil didistribusikan & diverifikasi telemetry-nya, namun Crashlytics mendeteksi 1 error pada `PushService._setupTokenManagement` untuk ditangani pada perbaikan berikutnya (`1.4.1+3`).

---

## 1. Informasi Kandidat Rilis

| Atribut | Nilai / Keterangan |
|---|---|
| **Nama Paket** | `campus_notify` (`com.example.campus_notify`) |
| **Versi (`pubspec.yaml`)** | `1.4.0+2` (naik dari `1.3.0+1` pada Minggu 13) |
| **Commit Referensi** | Diisi setelah commit kandidat rilis (`git rev-parse --short HEAD`) |
| **Artifak Rilis** | `build/app/outputs/bundle/release/app-release.aab` (dan `app-release.apk` untuk distribusi privat) |
| **Konfigurasi Signing** | Default `debug` key sementara pada `android/app/build.gradle.kts` (wajib diganti upload/release keystore privat untuk Play Console produksi; lihat bagian Keterbatasan) |

---

## 2. Bukti Pemeriksaan Pra-Rilis (Quality Gate)

| Tahap Pemeriksaan | Perintah | Status |
|---|---|---|
| **Dependensi** | `flutter pub get` | **LULUS (Code 0)** — Terpasang (`firebase_crashlytics: ^5.4.1`, `firebase_analytics: ^12.6.1`, `firebase_core: ^4.15.2`) |
| **Format Kode** | `dart format --output=none --set-exit-if-changed .` | **LULUS (Code 0)** — 56 berkas Dart terformat rapi |
| **Analisis Statis** | `flutter analyze --fatal-infos` | **LULUS (Code 0)** — *No issues found!* (0 error, 0 warning, 0 info) |
| **Unit & Widget Test** | `flutter test` | **LULUS (Code 0)** — 55/55 pengujian unit & widget lulus (termasuk `test/telemetry_service_test.dart`) |
| **Build AAB / APK Release** | `flutter build appbundle --release` / `flutter build apk --release` | **LULUS (Code 0)** — `app-release.aab` (`52.2 MB`) & `app-release.apk` (`52.4 MB`) berhasil dibuat (`../screenshots/release_build_local.png`) |

---

## 3. Bukti Distribusi Pengujian Internal

> **Catatan Jalur Distribusi:**  
> Jalur utama adalah **Google Play Console (Track Internal Testing)**. Apabila akses akun Play Console tidak tersedia, digunakan **Firebase App Distribution** sebagai jalur distribusi privat alternatif.

| Item Bukti | Keterangan / Hasil |
|---|---|
| **Layanan Distribusi** | **Firebase App Distribution** (jalur privat alternatif karena akun Google Play Console tidak tersedia) |
| **Versi & Build Number** | `1.4.0+2` (`1.4.0 (2)`) |
| **Daftar Tester** | 1 tester internal (`Invited: 1`, email pribadi disamarkan pada bukti gambar) |
| **Tautan Bukti Screenshot** | `../screenshots/distribution_release.png` & `../screenshots/app_telemetry_test.png` |
| **Keterbatasan Layanan** | Jika menggunakan `signingConfig = debug` dan/atau Firebase App Distribution, build belum menggunakan upload key Play App Signing produksi dan belum melalui review publik Google Play Store. |

---

## 4. Konfigurasi Telemetry & Hasil Uji Perangkat

### 4.1. Konfigurasi Firebase Crashlytics & Analytics
- Penanganan error fatal Flutter (`FlutterError.onError`) dan error platform asinkron (`PlatformDispatcher.instance.onError`) diaktifkan setelah `Firebase.initializeApp()` pada `lib/main.dart`.
- Plugin Gradle Crashlytics (`com.google.firebase.crashlytics` `3.0.6`) diterapkan pada `android/build.gradle.kts` dan `android/app/build.gradle.kts`.
- Layanan terpusat `TelemetryService` (`lib/core/monitoring/telemetry_service.dart`) menyaring parameter sensitif (`email`, `token`, `password`, `authorization`, `secret`, `uid`, `cookie`) sebelum mengirim data.

### 4.2. Kamus Event Analytics Non-Sensitif

| Nama Event | Pemicu | Parameter | Tujuan Monitoring |
|---|---|---|---|
| `beta_feedback_sent` | Tombol **Kirim Event Analytics** pada dialog Monitoring & Telemetry (`HomePage`) | `screen_name: 'home'` | Memastikan pipeline Firebase Analytics DebugView/Dashboard aktif pada build uji |
| `announcement_viewed` | Pengguna membuka halaman detail pengumuman (`AnnouncementPage`) | `screen_name: 'announcement_detail'`, `announcement_id` | Mengukur keterlibatan pengguna pada fitur pengumuman tanpa mengirim identitas pribadi |

### 4.3. Hasil Uji Perangkat & Verifikasi Dashboard

| Skenario Uji | Perangkat & Target | Hasil yang Diharapkan | Hasil Aktual & Bukti |
|---|---|---|---|
| **Instalasi Build Uji** | Perangkat Android fisik (tester internal) | Aplikasi terpasang dan berjalan normal dari login hingga beranda | **Berhasil** — APK `1.4.0 (2)` terpasang dan dialog **Monitoring & Telemetry (Beta)** terbuka (`../screenshots/app_telemetry_test.png`) |
| **Event Analytics Non-Sensitif** | Perangkat Android fisik | Event `beta_feedback_sent` tampil pada Firebase Analytics tanpa PII | **Berhasil** — Tampil pada **Analytics Realtime** (`beta_feedback_sent: 1`, `screen_view: 1`, `user_engagement: 2`, `first_open: 1`; lihat `../screenshots/analytics_dashboard.png`) |
| **Pelaporan Crashlytics** | Perangkat Android fisik | Error/crash uji tercatat di Crashlytics dengan versi `1.4.0` dan stack trace | **Berhasil & Menemukan Bug Nyata** — Crashlytics mencatat `1 crash / 1 user` pada `PushService._setupTokenManagement` (`[firebase_messaging/unknown] java.io.IOException`) di versi `1.4.0` (`../screenshots/crashlytics_dashboard.png`) |

---

## 5. Temuan, Dampak, Keputusan Rilis, & Triage

| ID | Temuan | Dampak | Keputusan Triage | Penanggung Jawab & Langkah Berikutnya |
|---|---|---|---|---|
| **MON-01** | Perlunya proteksi agar widget test tanpa inisialisasi Firebase native tidak gagal saat memanggil Analytics/Crashlytics | **Sedang** — Berpotensi menggagalkan CI `flutter test` jika `FirebaseAnalytics.instance` dipanggil langsung | **Selesai (Mitigasi)** — Dibungkus dalam `TelemetryService` dengan pengecekan `Firebase.apps.isNotEmpty` dan injeksi Riverpod | Dipertahankan; diverifikasi lewat `test/telemetry_service_test.dart` |
| **MON-02** | Penandatanganan APK/AAB masih memakai `signingConfigs.getByName("debug")` | **Tinggi untuk Play Console** — AAB dengan debug key ditolak oleh Google Play Console | **Tahan Rilis Produksi** (Hanya layak distribusi privat via Firebase App Distribution) | Mahasiswa menyiapkan upload keystore (`key.properties` + `.jks` di luar Git) sebelum unggah ke Google Play Console |
| **MON-03** | Dashboard Crashlytics menangkap exception nyata pada `PushService._setupTokenManagement` (`[firebase_messaging/unknown] java.io.IOException`) sehingga `Crash-free users` tercatat `0%` pada sesi uji pertama | **Tinggi** — Kegagalan pengambilan token FCM (`_fcm.getToken()`) saat gangguan jaringan/FIS mengakibatkan unhandled error di startup | **Tahan Perluasan Beta (HOLD)** — Tidak memperluas distribusi sebelum ditangani | Bungkus `_fcm.getToken()` pada `PushService._setupTokenManagement()` dengan `try/catch` dan laporkan sebagai error non-fatal via `TelemetryService.recordNonFatalError()`, lalu rilis kandidat `1.4.1+3` |

### Keputusan Rilis Saat Ini
- **Status Keputusan:** **HOLD (Tahan untuk Perluasan Beta & Produksi)** pada kandidat `1.4.0+2`.
- **Alasan & Langkah Berikutnya:**
  1. Distribusi privat (`Firebase App Distribution`), UI telemetry, Realtime Analytics (`beta_feedback_sent`), dan Crashlytics telah terverifikasi berfungsi end-to-end.
  2. Karena Crashlytics mendeteksi 1 issue nyata pada `PushService._setupTokenManagement`, tim wajib memperbaiki penanganan error FCM token tersebut sebelum menaikkan versi ke **`1.4.1+3`** dan melakukan uji ulang agar metrik *crash-free users* kembali ≥ 99%.
  3. Mengganti konfigurasi signing `debug` dengan upload keystore rilis (disimpan di luar Git) apabila akan dipublikasikan ke Google Play Console.

---

## 6. Catatan Penggunaan AI & Sanitasi Konteks Log

### 6.1. Daftar Konteks Log yang Disamarkan (*Sanitized*)
Sebelum potongan log atau stack trace dikirim ke asisten AI untuk membantu triage, seluruh elemen sensitif wajib disamarkan (juga ditegakkan otomatis di `TelemetryService.sanitizeText` & `sanitizeParameters`):
- Alamat email pengguna/tester (`mahasiswa@polinema.ac.id` -> `[REDACTED_EMAIL]`).
- Token autentikasi / JWT (`Bearer eyJ...` -> `Bearer [REDACTED_TOKEN]`).
- Query parameter sensitif pada URL (`?token=...`, `?key=...`, `?secret=...` -> `[REDACTED]`).
- Keystore password, `key.properties`, serta file konfigurasi rahasia lokal tidak pernah disertakan pada prompt AI maupun commit Git.

### 6.2. Ringkasan Penggunaan AI & Cara Verifikasi Saran AI
- **Peran AI:** Membantu menyusun modul `TelemetryService` beserta regex sanitasi PII, mengintegrasikan `FlutterError.onError` / `PlatformDispatcher.instance.onError` pada `main.dart`, menyesuaikan plugin Gradle Crashlytics (`3.0.6`), serta menyusun template dokumentasi laporan rilis.
- **Cara Memverifikasi Saran AI:**
  1. Menjalankan `dart format --output=none --set-exit-if-changed .` untuk memastikan kepatuhan format kode.
  2. Menjalankan `flutter analyze --fatal-infos` untuk memastikan tidak ada warning/error lint maupun API yang salah.
  3. Menjalankan `flutter test` termasuk pengujian unit baru `test/telemetry_service_test.dart` yang menguji penyamaran email, token, dan pengiriman event/error tiruan.
  4. Memverifikasi langsung pada perangkat uji dan dashboard Firebase Console bahwa event serta laporan error muncul pada versi `1.4.0+2` tanpa membawa data pribadi.
