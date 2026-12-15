# Laporan Rilis Beta & Monitoring — Week 14

## 1. Informasi Kandidat Rilis Beta

| Field | Nilai |
|---|---|
| Nama Aplikasi | Clean Notes Beta (`week7_clean_notes`) |
| Versi & Build Number | `1.2.0+21` (`pubspec.yaml`) |
| Target Track | Google Play Console Internal Testing / Firebase App Distribution |
| Format Distribusi | Android App Bundle (`.aab`) |
| Commit / Tag Git | *Menunggu commit & push setelah input Firebase & perangkat uji lengkap* |

## 2. Skema Telemetry (Non-Sensitif)

| Event / Sinyal | Sumber | Parameter yang Dikirim | Tujuan Evaluasi |
|---|---|---|---|
| `beta_feedback_sent` | `SettingsPage` | `{'screen_name': 'settings'}` | Mengukur keterlibatan tester mengirim sinyal beta tanpa PII. |
| `FlutterError.onError` & `PlatformDispatcher.instance.onError` | `main.dart` -> `initializeTelemetry()` | Stack trace & versi build (tanpa email/token/NIK) | Menangkap crash fatal Flutter dan async error. |
| `recordNonFatalError` (`beta_telemetry_check`) | `SettingsPage` (tombol uji non-fatal) | `StateError` + `reason` | Memastikan jalur pelaporan non-fatal ke Crashlytics aktif. |

Seluruh parameter sebelum dikirim disaring melalui `sanitizeTelemetryParameters(...)` di `lib/infrastructure/telemetry.dart` untuk membuang key sensitif (`email`, `token`, `password`, `nik`, `phone`, `secret`, `api_key`).

## 3. Hasil Pemeriksaan & Keterbatasan Layanan

- **Pemeriksaan kode lokal:** `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, dan `flutter test` lulus hijau.
- **Keterbatasan yang didokumentasikan secara jujur:**
  1. File konfigurasi proyek Firebase (`google-services.json` / `firebase_options.dart` hasil `flutterfire configure`) belum tersedia di repositori ini karena membutuhkan proyek Firebase milik mahasiswa sendiri.
  2. Akses akun **Google Play Console** dan distribusi perangkat melalui **Firebase App Distribution** belum dilakukan pada sesi ini karena memerlukan akun developer/console dan perangkat Android uji.
  3. Oleh karena itu, belum ada bukti screenshot dashboard Crashlytics/Analytics nyata; `initializeTelemetry()` dirancang aman dengan fallback `NoopTelemetryService` saat `google-services.json` belum terpasang.

## 4. Penggunaan AI untuk Analisis Log (Konteks Disamarkan)

- **Aturan redaksi sebelum mengirim log ke AI:** Hapus token (`Bearer ...`), email, NIK, nomor telepon, ID pengguna, dan URL privat.
- **Contoh prompt aman:**
  ```text
  Analisis stack trace Flutter berikut pada build 1.2.0+21 (Android 14).
  Semua token dan ID pengguna sudah disamarkan menjadi [REDACTED].
  Berikan 2 hipotesis akar masalah, bukti baris yang perlu dicek, dan langkah reproduksi.
  ```
- **Cara verifikasi:** Reproduksi secara lokal, cocokkan nomor baris dengan stack trace asli, lalu tambahkan regression test di `test/` sebelum merilis build `1.2.0+22`.

## 5. Keputusan Rilis & Langkah Berikutnya

- **Keputusan saat ini:** **Siap untuk konfigurasi `flutterfire configure` dan build `.aab` beta**, belum diperluas ke pengguna luar sebelum uji perangkat internal dan verifikasi Crashlytics/Analytics selesai.
- **Langkah selanjutnya:**
  1. Jalankan `flutterfire configure` dan tambahkan `google-services.json` (jangan commit secret sensitif).
  2. Jalankan `flutter build appbundle --release` dan unggah ke Internal Testing / Firebase App Distribution.
  3. Picu event `beta_feedback_sent` dan uji non-fatal error di perangkat uji, lalu simpan screenshot dashboard ke `screenshots/`.
