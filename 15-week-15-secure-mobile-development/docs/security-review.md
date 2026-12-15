# Security Review & Hardening — Week 15

Ringkasan review statis, pemetaan **OWASP Mobile Top 10 (2024)**, temuan berformat standar (`SEC-001` dst.), serta evaluasi AI Prompt Challenge pada project `15-week-15-secure-mobile-development/`.

## 1. Pemeriksaan Awal pada Kode

- `flutter analyze --fatal-infos` dan `flutter test` dijalankan setelah hardening.
- Pencarian indikasi secret di `lib/` (`Select-String` untuk `api_key|secret|password|token`): hanya merujuk pada nama konstanta/key penyimpanan (`_apiKeyStorageKey = 'ai_api_key'`, `_accessKey = 'access_token'`, `blockedKeys`), **0 secret hardcoded**.

## 2. Daftar Temuan & Bukti Perbaikan

| ID | Temuan | Bukti & Lokasi | Dampak | Kemungkinan | Severity | Mitigasi & Bukti Verifikasi | Status |
|---|---|---|---|---|---|---|---|
| **SEC-001** | `AndroidManifest.xml` belum menonaktifkan `allowBackup` dan `usesCleartextTraffic`, serta belum memiliki `network_security_config.xml` (**M5, M8**). | Sebelumnya `<application>` hanya berisi `label`, `name`, dan `icon`. | Backup ADB dapat menyalin data lokal aplikasi; konfigurasi default platform lebih longgar terhadap cleartext/user CA. | Sedang | **Tinggi** | Menambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `res/xml/network_security_config.xml` (`cleartextTrafficPermitted="false"`, trust anchor sistem saja). | **Diperbaiki** |
| **SEC-002** | Base URL HTTP client belum memvalidasi skema HTTPS dan belum menyediakan helper certificate pinning (**M5**). | `lib/infrastructure/http_client.dart` sebelumnya langsung mengisi string URL tetap tanpa validasi skema atau `SecurityContext`. | Potensi downgrade ke HTTP saat konfigurasi URL diubah per environment atau serangan MitM jika sertifikat CA palsu diterima. | Sedang | **Tinggi** | Menambahkan `AppConfig.validateHttpsBaseUrl` (`--dart-define=API_BASE_URL`) dan `buildPinnedDio` (`SecurityContext(withTrustedRoots: false)`, `badCertificateCallback = (_, _, _) => false`) + uji negatif di `test/security_hardening_test.dart`. | **Diperbaiki** |
| **SEC-003** | `cleanErrorMessage` di `lib/core/format.dart` meneruskan teks exception mentah ke UI tanpa menyamarkan token/email (**M1, M6**). | `error.toString().replaceFirst('Exception: ', '')` berpotensi menampilkan `Bearer ...` atau email jika error HTTP/auth diteruskan. | Token atau data pribadi pengguna terlihat pada SnackBar/layar error maupun screenshot laporan bug. | Sedang | **Sedang** | Menambahkan `redactSensitiveTokens` di `cleanErrorMessage` dan `logSecurityEvent` (aktif hanya saat `kDebugMode`) + unit test di `test/security_hardening_test.dart`. | **Diperbaiki** |
| **SEC-004** | Penyimpanan token belum memiliki abstraksi `TokenStore` teruji dengan validasi input kosong (**M1, M9**). | Sebelumnya hanya ada `ApiKeyStore` untuk fitur AI; kebutuhan sesi autentikasi (`TokenStore`) belum punya kontrak + uji negatif logout. | Risiko token tersisa setelah logout atau token kosong tersimpan diam-diam. | Rendah | **Sedang** | Menambahkan `TokenStore` + `SecureTokenStore` (`flutter_secure_storage`) di `lib/infrastructure/secure_token_store.dart` + `FakeTokenStore` test (`save`, `clear`, tolak kosong). | **Diperbaiki** |

## 3. AI Prompt Challenge & Verification Checklist

### Prompt (Potongan Kode Tersamarkan)
```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter, autentikasi token, Dio, penyimpanan lokal SQLite & flutter_secure_storage.
Tugas: petakan potongan kode http_client.dart & format.dart (sudah disamarkan) ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan: kategori, alasan, dampak, bukti yang perlu diperiksa, dan langkah verifikasi.
Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.
```

### Checklist Verifikasi AI
- [x] **Merujuk kode nyata:** Temuan merujuk `http_client.dart`, `format.dart`, dan `AndroidManifest.xml` versi saat ini.
- [x] **False positive disaring:** Saran AI untuk mengenkripsi seluruh database SQLite catatan publik/non-sensitif dengan AES manual (*custom crypto*) **ditolak** (berisiko **M10 Insufficient Cryptography** dan tidak sebanding untuk catatan non-kredensial; data sensitif tetap dipisahkan ke `flutter_secure_storage`).
- [x] **Versi paket valid:** `IOHttpClientAdapter` (`package:dio/io.dart`) dan `FlutterSecureStorage` terverifikasi kompatibel dengan `dio: ^5.11.1` & `flutter_secure_storage: ^11.2.0` (`flutter analyze --fatal-infos` bersih).
- [x] **Teruji:** Seluruh perbaikan diverifikasi oleh 5 test baru di `test/security_hardening_test.dart`.
