# Week 14: Deployment dan Monitoring

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Ringkasan Implementasi

Melanjutkan aplikasi dari Minggu 12 di **`14-week-14-deployment-monitoring/`** sebagai kandidat rilis beta (`1.2.0+21`) dengan integrasi monitoring non-sensitif:

1. **Versi & Kandidat Rilis (`pubspec.yaml`)**:
   - Versi dinaikkan ke `1.2.0+21` untuk membedakan build distribusi beta dari versi pengembangan awal (`1.0.0+1`).
2. **Firebase Crashlytics & Analytics (`lib/infrastructure/telemetry.dart`, `lib/main.dart`)**:
   - `initializeTelemetry()` menginisialisasi `Firebase.initializeApp()`, menghubungkan `FlutterError.onError` dan `PlatformDispatcher.instance.onError` ke `FirebaseCrashlytics.instance`, serta menyediakan fallback aman `NoopTelemetryService` saat proyek belum memiliki `google-services.json`.
   - `sanitizeTelemetryParameters()` menyaring key sensitif (`email`, `token`, `password`, `nik`, `phone`, `secret`, `api_key`) sebelum event dikirim.
3. **Aksi Verifikasi Telemetry (`lib/features/settings/presentation/pages/settings_page.dart`)**:
   - Mengirim event non-sensitif `beta_feedback_sent` (`{'screen_name': 'settings'}`).
   - Memicu laporan non-fatal uji (`beta_telemetry_check`) untuk verifikasi dashboard Crashlytics.

## Cara Menjalankan

```bash
cd 14-week-14-deployment-monitoring
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
# Setelah flutterfire configure & google-services.json terpasang:
flutter build appbundle --release
```

## Hasil Verifikasi & Keterbatasan

- `dart format --output=none --set-exit-if-changed .`: **Formatted 45 files (0 changed)**.
- `flutter analyze --fatal-infos`: **No issues found!**.
- `flutter test`: **26/26 test lulus** (termasuk 2 test privasi telemetry dan aksi beta di `test/telemetry_test.dart`).
- **Proyek Firebase Terdaftar (`console.firebase.google.com`):**
  - **Project ID:** `clean-notes-244107020079` (Project Number: `432519313151`, Google Analytics aktif).
  - **Android App:** `Clean Notes` (`com.example.week7_clean_notes`), Firebase App ID: `1:432519313151:android:88a8c5b54541e125b9beca`.
  - **Screenshot Firebase Console:** [01_firebase_project_app.png](screenshots/01_firebase_project_app.png) & [02_firebase_crashlytics_setup.png](screenshots/02_firebase_crashlytics_setup.png).
- **Yang belum dilakukan (menunggu file `google-services.json` lokal & akun Play Console):** Menempatkan file `google-services.json` yang sudah diunduh dari browser ke `android/app/google-services.json`, mengunggah `.aab` ke Google Play Console Internal Testing / Firebase App Distribution, dan memicu event live ke dashboard. Detail laporan ada di [docs/release-report.md](docs/release-report.md).

## Refleksi

1. **Bukti apa yang diperlukan sebelum memperluas distribusi beta?**
   Persentase *crash-free users/sessions* tetap tinggi pada perangkat tester internal, tidak ada crash fatal pada alur utama (buka daftar, tambah/edit catatan, sync), event Analytics tercatat sesuai skema, dan catatan umpan balik tester tidak menunjukkan bug pemblokir.
2. **Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**
   Jika ditemukan crash pada alur utama, regresi data lokal, atau peningkatan error jaringan yang berdampak luas, distribusi ditahan/di-rollback pada track internal sampai bug direproduksi, diperbaiki dengan test regresi, dan nomor build dinaikkan (`1.2.0+22`).
3. **Data apa yang tidak perlu dikirim ke layanan monitoring?**
   Kredensial (`access_token`, `refresh_token`, API key), password, NIK, nomor telepon, alamat email, isi catatan pribadi pengguna, dan URL privat bertanda tangan.
