# AI Log — Week 10 (Integrasi Fitur AI: Asisten Catatan)

Dokumentasi perancangan prompt, privasi, dan verifikasi fitur **Asisten Catatan AI** di `10-week-10-ai-feature-integration/`.

## 1. Prompt Sistem

```text
Kamu asisten catatan kampus yang ramah. Jawab dalam Bahasa Indonesia secara ringkas maksimal 3 kalimat dan jangan meminta atau mengulangi data pribadi.
```

## 2. User Prompt & Konteks yang Dikirim

```text
Daftar judul catatan (anonim): <judul_catatan_tersanitasi>.
Pertanyaan pengguna: <pertanyaan_tersanitasi>
```

Sebelum dikirim ke `GeminiAiRepository`, seluruh input disaring oleh `AskAiAssistant.redactSensitiveData(...)`:
- Alamat email -> `[EMAIL_DISAMARKAN]`
- Nomor 12–16 digit (NIK / rekening) -> `[ID_DISAMARKAN]`
- Nomor telepon (`+62...` / `08...`) -> `[TELEPON_DISAMARKAN]`
- Pola API key (`AIza...`, `sk-...`) -> `[TOKEN_DISAMARKAN]`

## 3. Contoh Output Awal AI & Verifikasi

- **Output awal yang diuji (simulasi respons Gemini):**
  `"Prioritas Anda hari ini adalah menyelesaikan catatan 'Ujian Mobile' dan 'Tugas Praktikum' sebelum tenggat."`
- **Verifikasi keamanan & fallback:**
  1. API key tidak pernah ditulis di kode sumber (`grep` `AIza` pada `lib/` = 0 temuan); kunci disimpan lewat `SecureApiKeyStore` (`flutter_secure_storage`) dan dikirim lewat header `x-goog-api-key` (bukan query parameter URL).
  2. Ketika API key belum diisi, mode offline aktif, atau HTTP 429/error jaringan terjadi, `AskAiAssistant` mengembalikan ringkasan fallback lokal tanpa membuat aplikasi crash.
  3. Respons yang sama di-cache di memori (`_responseCache`) dan kuota sesi dibatasi maksimal 20 request (`maxSessionRequests = 20`) untuk mencegah pemborosan biaya API.
