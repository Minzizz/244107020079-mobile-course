# Week 13: CI/CD dan Otomatisasi

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Pipeline CI/CD (`.github/workflows/flutter-ci.yml`)

Pipeline otomatisasi GitHub Actions ditempatkan di root repository (`.github/workflows/flutter-ci.yml`) dengan prinsip *least privilege* (`permissions: contents: read`) dan *concurrency cancellation*.

### Alur Pipeline
1. **Trigger:** `push` ke `main`, `pull_request` ke `main`, atau manual lewat `workflow_dispatch`.
2. **Environment:** `ubuntu-latest`, Java 17 (`temurin`), Flutter channel `stable`.
3. **Pemeriksaan Kualitas (Quality Gate):**
   - `flutter pub get`
   - `dart format --output=none --set-exit-if-changed .`
   - `flutter analyze --fatal-infos`
   - `flutter test --coverage`
4. **Build & Artefak:**
   - `flutter build apk --release`
   - `flutter build appbundle --release`
   - Unggah `app-release.apk` dan `app-release.aab` ke artefak `android-builds` (`retention-days: 7`).

## Rencana Versioning & Keamanan

- **Versi berikutnya:** `1.1.0+2` (dari `1.0.0+1`), menggunakan Semantic Versioning (`MAJOR.MINOR.PATCH+BUILD_NUMBER`) untuk menandai penambahan fitur minor (Search + Asisten AI + Optimasi Performa + QA Suite) sebelum rilis beta Minggu 14 (`1.2.0+21`).
- **Tag rilis:** Tag seperti `v1.1.0` hanya ditempelkan pada commit yang lulus seluruh step CI.
- **Risiko keamanan yang masih perlu ditangani:**
  - Build release pada pipeline saat ini belum memakai **keystore produksi**; signing key (`upload-keystore.jks`), `KEYSTORE_PASSWORD`, dan `KEY_ALIAS` wajib disimpan di **GitHub Actions Secrets** dan hanya diinjeksikan pada workflow rilis terproteksi (bukan pada PR dari fork).
  - Nilai `--dart-define` ikut terkompilasi ke binary sehingga tidak boleh dipakai untuk secret sensitif.

## Bukti Pemeriksaan Lokal & Remote GitHub Actions

- **Pemeriksaan lokal** (`dart format`, `flutter analyze --fatal-infos`, `flutter test --coverage`) lulus hijau pada codebase project.
- **Eksekusi GitHub Actions:** **Lulus hijau (`completed / success`)** pada [Run #49589464332](https://github.com/Minzizz/244107020079-mobile-course/actions/runs/49589464332) (commit `121e017089ad7de1974821ad0caa3617fbd6aaca`, setelah perbaikan pin `flutter-version: '3.47.2'` untuk menghindari `deprecated_member_use` info pada Flutter `3.50.3`).
- **Artefak `android-builds`:** Berhasil diunggah (`ID 16904152486`, `80.663.848` byte, berisi `app-release.apk` dan `app-release.aab`). Detail lengkap di [docs/ci-cd-report.md](docs/ci-cd-report.md).

## Refleksi

1. **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
   Ketidakkonsistenan formatting (`dart format`), info/warning linter seperti `prefer_initializing_formals`, error tipe parameter pada test, serta regresi widget test jika ada perubahan UI/logika yang merusak alur utama.
2. **Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?**
   Commit SHA pemicu, log step yang gagal (`analyze`, `test`, atau `gradle`), versi Flutter/Java di runner, pesan error beserta stack trace, dan perbedaan perubahan (`git diff`) pada PR tersebut.
3. **Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**
   Konfigurasi signing keystore produksi, review permission Android (`AndroidManifest.xml`), pengujian fungsional langsung pada perangkat fisik, catatan rilis, dan persetujuan pengiriman ke track Google Play Console / Firebase App Distribution.
