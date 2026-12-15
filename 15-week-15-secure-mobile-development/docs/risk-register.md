# Risk Register & Mini Project Security Review — Week 15

## 1. Risk Register (Risiko Sisa & Keputusan Penerimaan Risiko)

| ID | Risiko Sisa | Kontrol yang Sudah Ada | Keputusan | Justifikasi | Pemilik & Jadwal Tinjau |
|---|---|---|---|---|---|
| **RSK-01** | Perangkat pengguna yang di-root tetap dapat membaca memori proses saat aplikasi berjalan. | Token disimpan di `flutter_secure_storage`, dibersihkan saat logout (`TokenStore.clear`), dan disamarkan pada log/error. | **Diterima dengan kontrol kompensasi** | Klien mobile tidak dapat mencegah 100% inspeksi memori di perangkat yang sepenuhnya dikendalikan pemiliknya; otorisasi dan validasi kritis tetap harus ditegakkan di server. | Developer; ditinjau tiap rilis minor. |
| **RSK-02** | `buildPinnedDio` belum mengikat sertifikat CA backend produksi karena aplikasi memakai API publik simulasi (`jsonplaceholder.typicode.com`). | `network_security_config.xml` membatasi trust ke CA sistem (`cleartextTrafficPermitted="false"`); helper `buildPinnedDio` sudah siap pakai. | **Diterima sementara** | Sesuai panduan OWASP/codelab, domain pihak ketiga yang tidak dikendalikan tidak boleh di-pin karena rotasi sertifikat di luar kendali akan memutus akses seluruh pengguna. | Developer; diaktifkan saat backend kampus sendiri tersedia. |
| **RSK-03** | Build obfuscated APK (`--obfuscate --split-debug-info`) dan uji dinamis `adb shell run-as` pada emulator Android. | Build `app-release.apk` (49.7 MB) + `build/symbols` berhasil; `adb shell run-as com.example.week7_clean_notes cat shared_prefs/FlutterSharedPreferences.xml` membuktikan tidak ada token/API key plaintext di `SharedPreferences`. | **Selesai diverifikasi** | Terbukti pada emulator `emulator-5554` bahwa data sensitif terisolasi di `FlutterSecureStorage.xml`, sedangkan `FlutterSharedPreferences.xml` hanya memuat `flutter.last_opened_at`. | Mahasiswa; selesai sebelum demo final project. |

## 2. Mini Project / Industry Challenge — Skenario Aplikasi Kampus (`Clean Notes & Campus Notify`)

- **Skenario dipilih:** Aplikasi produktivitas & informasi akademik mahasiswa berbasis Flutter (`Clean Notes` + integrasi AI & API kampus). *(Catatan: silakan sesuaikan apabila Anda ingin memilih skenario spesifik lain seperti inventaris lab atau pemantauan kesehatan.)*
- **Tiga aset paling kritis & ancamannya:**
  1. **Token sesi & API key pengguna** — ancaman pencurian dari penyimpanan lokal plaintext atau kebocoran log (`M1, M9`).
  2. **Lalu lintas autentikasi & sinkronisasi data akademik** — ancaman penyadapan MitM di Wi-Fi publik (`M5`).
  3. **Data pribadi mahasiswa (NIM, email, catatan)** — ancaman kebocoran ke pihak ketiga lewat prompt AI atau telemetri berlebih (`M6`).
- **Dua kontrol wajib diterapkan:**
  1. Penyimpanan kredensial eksklusif melalui `TokenStore`/`ApiKeyStore` berbasis `flutter_secure_storage` dengan penghapusan penuh saat logout.
  2. Transportasi wajib HTTPS (`usesCleartextTraffic="false"`, `network_security_config.xml`, `validateHttpsBaseUrl`) + redaksi PII pada log, error, dan prompt AI.
- **Dua risiko yang secara sadar diterima:**
  1. *Reverse engineering* kode klien pada perangkat root setelah obfuscation (karena obfuscation hanya mempersulit analisis, bukan kontrol otorisasi).
  2. Penundaan certificate pinning ke domain publik pihak ketiga sampai backend kampus yang dikendalikan sendiri siap dengan jadwal rotasi sertifikat.
- **Rencana verifikasi 1 sprint (2 minggu):**
  - *Hari 1–3:* Audit statis (`flutter analyze --fatal-infos`, grep secret, review `AndroidManifest.xml`).
  - *Hari 4–7:* Penulisan unit & negative test (`TokenStore`, redaksi PII, validasi HTTPS, pinning reject).
  - *Hari 8–10:* Build release terobfuskasi (`--obfuscate --split-debug-info=build/symbols`) & uji `adb shell run-as` pada emulator debug.
  - *Hari 11–14:* Pemindaian statis APK (opsional MobSF), pembaruan risk register, dan regresi akhir sebelum rilis.
- **Trade-off keamanan vs kegunaan vs jadwal:**
  - Memasang certificate pinning terburu-buru tanpa prosedur backup pin/rotasi berisiko membuat seluruh mahasiswa terkunci saat sertifikat server diperbarui; oleh karena itu dipilih penegakan HTTPS ketat + trust anchor sistem terlebih dahulu dalam jadwal sprint ini sambil menyiapkan `buildPinnedDio` untuk tahap produksi.
