# Threat Model — Week 15 (Clean Notes Portfolio)

Identifikasi aset kritis, ancaman, kontrol yang tersedia, dan tingkat risiko awal menggunakan kerangka 4 pertanyaan threat modeling serta pemetaan OWASP Mobile Top 10 (2024).

## 1. Empat Pertanyaan Threat Modeling

1. **Apa yang dilindungi?** API key Gemini pengguna, access/refresh token sesi (pada integrasi `TokenStore`), isi catatan lokal di SQLite, endpoint API & integritas komunikasi HTTPS, serta data telemetri/log aplikasi.
2. **Siapa yang berpotensi menyalahgunakan?** Penyerang di jaringan publik (MitM), pihak dengan akses fisik ke perangkat yang di-root/backup tidak terenkripsi, atau kebocoran lewat log/repository.
3. **Bagaimana jalur serangannya?** Penyimpanan lokal plaintext (`SharedPreferences`/backup), lalu lintas HTTP cleartext atau CA palsu, log debug/pesan error yang mencetak token/PII, dan secret yang tertanam di binary/Git.
4. **Kontrol apa yang tersedia?** `flutter_secure_storage`, `AndroidManifest.xml` (`allowBackup="false"`, `usesCleartextTraffic="false"`), `network_security_config.xml`, `buildPinnedDio` + `validateHttpsBaseUrl`, redaksi log/error, dan obfuscation build release.

## 2. Tabel Aset & Risiko Awal

| ID | Aset | Klasifikasi | Ancaman & Jalur Serangan (OWASP 2024) | Kontrol yang Ada / Diterapkan | Tingkat Risiko Awal |
|---|---|---|---|---|---|
| A1 | **Gemini API Key & Token Sesi** | Terbatas | Kebocoran dari `SharedPreferences`, backup ADB, atau hardcode di source/Git (**M1, M9**) | `SecureApiKeyStore` & `SecureTokenStore` (`flutter_secure_storage`), `android:allowBackup="false"`, tidak ada secret di repo | **Tinggi** |
| A2 | **Komunikasi API & Sinkronisasi** | Konfidensial | Penyadapan jaringan publik (HTTP cleartext) atau sertifikat palsu (**M5**) | `usesCleartextTraffic="false"`, `network_security_config.xml` (hanya CA sistem), `validateHttpsBaseUrl`, helper `buildPinnedDio` | **Tinggi** |
| A3 | **Prompt Pengguna & Isi Catatan** | Konfidensial | Data pribadi (NIK, email, no. HP) ikut terkirim ke layanan AI cloud atau Analytics (**M6**) | `AskAiAssistant.redactSensitiveData` dan `sanitizeTelemetryParameters` | **Sedang** |
| A4 | **Pesan Error & Log Aplikasi** | Internal | Token (`Bearer ...`), API key, atau email tercetak di `debugPrint`/UI error (**M1, M6**) | `cleanErrorMessage` memanggil `redactSensitiveTokens`; `logSecurityEvent` aktif hanya saat `kDebugMode` | **Sedang** |
| A5 | **Konfigurasi Environment & Binary** | Internal | URL privat/secret diekstrak dari binary APK atau modifikasi kode klien (**M7, M8**) | `--dart-define=API_BASE_URL` di `AppConfig`, rencana build `--obfuscate --split-debug-info=build/symbols` | **Sedang** |
