# Week 10: Integrasi Fitur AI

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Fitur yang Diintegrasikan

Melanjutkan project catatan bersih (`week9_clean_notes`) dengan menambahkan fitur **Asisten Catatan AI** (`lib/features/ai_assistant/`, rute `/ai-chat`):

1. **Penyimpanan API Key Aman (`SecureApiKeyStore`)**:
   - Menggunakan `flutter_secure_storage` (`key: 'ai_api_key'`) — tidak ada API key yang di-hardcode di source code.
   - Pengguna dapat mengisi, memperbarui, atau menghapus API key Gemini melalui dialog pengaturan di `AiChatPage`.
2. **Privasi & Sanitasi Input (`AskAiAssistant.redactSensitiveData`)**:
   - Menyaring email, NIK/ID 12–16 digit, nomor telepon (`+62`/`08`), dan pola token (`AIza...`, `sk-...`) sebelum dikirim ke cloud AI.
   - Konteks yang dikirim dibatasi maksimal 10 judul catatan anonim.
3. **Cache Lokal, Pembatasan Kuota & Fallback (`GeminiAiRepository` & `AskAiAssistant`)**:
   - Cache respons di memori mencegah pemanggilan API berulang untuk pertanyaan dan konteks yang identik.
   - Pembatasan kuota sesi (`maxSessionRequests = 20`) untuk mengendalikan biaya API.
   - Mode fallback lokal otomatis aktif saat API key belum diisi, mode offline aktif, atau terjadi error/rate limit (429).

## Tabel Risiko & Mitigasi Privasi dan Biaya

| Risiko | Dampak | Mitigasi yang Diterapkan |
|---|---|---|
| Kebocoran data pribadi pengguna | NIK, nomor HP, atau email terkirim ke pihak ketiga | `AskAiAssistant.redactSensitiveData` menyamarkan PII sebelum request dan hanya mengirim judul catatan (maks. 10). |
| Kebocoran API key di repositori | Penyalahgunaan kuota berbayar orang lain | `SecureApiKeyStore` menyimpan kunci di `flutter_secure_storage` dan mengirim via header `x-goog-api-key`, bukan URL query/hardcode. |
| Biaya API melonjak | Request berulang atau spam dari UI | Cache respons in-memory (`_responseCache`), guard `isLoading`, serta batas kuota sesi (`maxSessionRequests = 20`). |
| Layanan AI down / offline / 429 | Aplikasi macet atau menampilkan stack trace mentah | Fallback lokal merangkum topik catatan dari memori lokal dan menampilkan pesan ramah pengguna. |

## Cara Menjalankan

```bash
cd 10-week-10-ai-feature-integration
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter run
```

*(Untuk menguji respons LLM sungguhan, masukkan Gemini API key Anda pada tombol ikon kunci di pojok kanan atas halaman `/ai-chat`.)*

## Hasil Verifikasi

- `dart format --output=none --set-exit-if-changed .`: **Formatted 40 files (0 changed)**.
- `flutter analyze`: **No issues found!** (ran in 10.5s).
- `flutter test`: **15/15 test lulus** (termasuk 3 unit test redaksi privasi/fallback dan 1 widget test `AiChatPage` di `test/ai_assistant_test.dart`).
- **Uji Live Emulator (`emulator-5554`):** API key dimasukkan via dialog ke `flutter_secure_storage`, endpoint `gemini-3.5-flash-lite` berhasil merespons ringkasan catatan secara langsung (`screenshots/03_ai_chat_response.png`), serta `adb shell run-as` memastikan `FlutterSharedPreferences.xml` tidak menyimpan API key.
- Log prompt & verifikasi: [docs/ai-log.md](docs/ai-log.md).
- Screenshot aplikasi: [screenshots/](screenshots/).

## Refleksi

1. **Fitur AI mana yang Anda integrasikan dan mengapa?**
   Fitur Chat Asisten Catatan AI, karena paling relevan untuk membantu pengguna merangkum catatan dan menentukan prioritas tanpa meninggalkan aplikasi.
2. **Bagaimana Anda melindungi privasi pengguna saat menggunakan AI API?**
   API key disimpan di `flutter_secure_storage`, tidak pernah di-hardcode, dikirim melalui header HTTPS, serta seluruh prompt dan judul catatan melewati penyaringan regex (`redactSensitiveData`) untuk menyamarkan email, NIK, nomor telepon, dan token.
3. **Fallback apa yang Anda sediakan jika layanan AI error?**
   `AskAiAssistant` menyediakan *local fallback summary* yang merangkum daftar judul catatan lokal beserta penanda visual `Fallback Lokal` dan pesan error ramah ketika API key kosong, offline, atau terjadi error HTTP/rate limit.
4. **Satu hal yang Anda pelajari tentang UX fitur AI di mobile?**
   Pengguna membutuhkan kejelasan status kuota, indikator loading (`LinearProgressIndicator`), tombol cepat (*suggestion chips*), dan fallback yang tetap berguna ketika koneksi seluler tidak stabil.
