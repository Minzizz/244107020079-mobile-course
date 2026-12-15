# Week 15: Secure Mobile Development

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Tujuan & Ruang Lingkup

Meninjau keamanan aplikasi final project (`14-week-14-deployment-monitoring` -> **`15-week-15-secure-mobile-development/`**) berdasarkan **OWASP Mobile Top 10 (2024)**, menerapkan hardening nyata pada kode dan konfigurasi Android, memverifikasi dengan uji negatif, serta menyusun threat model dan risk register.

## Ringkasan Hardening yang Diterapkan

1. **Konfigurasi Environment Eksplisit (`lib/core/app_config.dart`)**:
   - Memisahkan `API_BASE_URL` melalui `--dart-define` dengan validasi wajib skema HTTPS (`AppConfig.validateHttpsBaseUrl`) dan tanpa menyimpan secret di kode sumber.
2. **Keamanan Jaringan & Certificate Pinning (`lib/infrastructure/http_client.dart`)**:
   - Menolak URL non-HTTPS pada `createJsonPlaceholderDio()` dan menambahkan helper `buildPinnedDio(pinnedCaBytes)` berbasis `SecurityContext(withTrustedRoots: false)` serta `badCertificateCallback = (_, _, _) => false`.
3. **Hardening Android (`AndroidManifest.xml` & `res/xml/network_security_config.xml`)**:
   - Mengatur `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `network_security_config.xml` yang hanya mempercayai CA sistem tanpa cleartext traffic.
4. **Penyimpanan Token Aman & Teruji (`lib/infrastructure/secure_token_store.dart`)**:
   - Kontrak `TokenStore` + `SecureTokenStore` (`flutter_secure_storage`) untuk menyimpan & membersihkan `access_token` dan `refresh_token`, lengkap dengan penolakan input token kosong.
5. **Redaksi Log & Pesan Error (`lib/core/format.dart`, `lib/core/security_logger.dart`)**:
   - `cleanErrorMessage` menyamarkan `Bearer ...`, API key (`AIza...`, `sk-...`), dan email sebelum ditampilkan ke UI; `logSecurityEvent` hanya aktif saat `kDebugMode`.

## Dokumen Keamanan

- Threat Model (5 aset kritis): [docs/threat-model.md](docs/threat-model.md)
- Security Review, Temuan (`SEC-001`–`SEC-004`) & AI Verification: [docs/security-review.md](docs/security-review.md)
- Risk Register & Mini Project Industry Challenge: [docs/risk-register.md](docs/risk-register.md)
- Panduan Screenshot Bukti Perangkat: [screenshots/README.md](screenshots/README.md)

## Cara Menjalankan & Memverifikasi

```bash
cd 15-week-15-secure-mobile-development
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
# Build release terobfuskasi (pada environment dengan Android SDK/device):
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

## Hasil Verifikasi

- `dart format --output=none --set-exit-if-changed .`: **Formatted 49 files (0 changed)**.
- `flutter analyze --fatal-infos`: **No issues found!** (ran in 9.8s).
- `flutter test --coverage`: **31/31 test lulus** (termasuk 5 uji keamanan & negatif di `test/security_hardening_test.dart`).
- **Build Release Terobfuskasi (`--obfuscate --split-debug-info=build/symbols`):** `app-release.apk` (`49.7 MB` / `52.150.902` byte) berhasil dibangun beserta 3 file simbol (`app.android-arm.symbols`, `app.android-arm64.symbols`, `app.android-x64.symbols`).
- **Uji Dinamis Emulator (`adb shell run-as com.example.week7_clean_notes`):**
  - `shared_prefs/FlutterSharedPreferences.xml` hanya berisi preferensi non-sensitif (`flutter.last_opened_at`), tanpa token maupun API key.
  - Kunci API tersimpan terpisah dalam `FlutterSecureStorage.xml` / `FlutterSecureKeyStorage.xml`.
  - Screenshot aplikasi berjalan di emulator tersimpan di `screenshots/03_app_running_emulator.png`.

## Refleksi

1. **Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?**
   Penyimpanan kredensial/API key yang tidak terlindungi (**M1/M9**) dan komunikasi jaringan tanpa TLS ketat (**M5**), karena kebocoran kunci atau sesi di perangkat/jaringan publik langsung memungkinkan pihak lain mengakses API dan data pengguna.
2. **Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?**
   Sebelumnya `AndroidManifest.xml` belum menonaktifkan `allowBackup` maupun `usesCleartextTraffic`, serta `cleanErrorMessage` belum menyamarkan token pada pesan error. Perbaikan diprioritaskan berdasarkan dampak tertinggi (konfigurasi manifest + validasi HTTPS/pinning + redaksi error/log + uji negatif `TokenStore`).
3. **Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?**
   Usulan AI untuk mengimplementasikan enkripsi AES manual sendiri pada tabel catatan lokal ditolak karena berisiko jatuh ke **M10 Insufficient Cryptography** (manajemen kunci lemah), sementara catatan non-kredensial tidak membutuhkannya dan data rahasia tetap dipisah ke `flutter_secure_storage`.
4. **Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?**
   Risiko inspeksi memori pada perangkat root (`RSK-01`) dan penundaan pinning terhadap domain pihak ketiga (`RSK-02`) diterima secara terdokumentasi di [docs/risk-register.md](docs/risk-register.md), karena validasi otorisasi utama berada di server dan pinning ke server eksternal tanpa kendali rotasi sertifikat berisiko memutus akses pengguna.
