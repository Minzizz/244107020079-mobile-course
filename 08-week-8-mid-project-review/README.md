# Week 8: Mid Project Review & Code Review

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Status Paruh Semester

Project yang direview adalah **`week7_clean_notes`** (`07-week-7-clean-architecture/week7_clean_notes/`), yaitu hasil refactor Clean Architecture (feature-first) dari aplikasi catatan offline-first (`notes`, `posts`, `settings`).

### Ringkasan Kondisi Saat Ini
- **Arsitektur:** Feature-first Clean Architecture (`presentation -> domain <- data` + `core/` + `infrastructure/`).
- **Fitur Utama:**
  - `notes`: CRUD catatan SQLite lokal, flag `dirty`, simulasi mode offline, dan sinkronisasi antrean (`SyncNotes`).
  - `posts`: Cache-first feed dari JSONPlaceholder (`/posts`) ke tabel `cached_posts` SQLite.
  - `settings`: Preferensi tema gelap/terang (`SharedPreferences`) dan pencatatan waktu buka terakhir.
- **Stack Teknologi:** Flutter & Dart, `flutter_riverpod`, `go_router`, `sqflite`, `shared_preferences`, `dio`.

## Hasil Pemeriksaan Otomatis (`week7_clean_notes`)

| Pemeriksaan | Perintah | Hasil | Catatan |
|---|---|---|---|
| Static Analysis | `flutter analyze` | **No issues found!** | Bersih (0 error, 0 warning, 0 info). |
| Unit & Widget Test | `flutter test` | **7/7 lulus** | `6` unit test (`get_notes_test.dart`) + `1` widget test (`widget_test.dart`). |
| Formatter | `dart format --output=none --set-exit-if-changed .` | **18 file perlu format** | Temuan nyata Week 8 — diperbaiki dan dijaga lewat CI pada PR berikutnya. |
| Sterilitas Layer | 3 pemeriksaan `Select-String` / `grep` | **0 pelanggaran** | `domain/` dan `core/` steril dari `flutter`, `dio`, `sqflite`, `shared_preferences`. |

## Peta Issue & Pull Request (Rencana & Status)

> **Catatan:** Peer review bersama teman sekelas di-skip sesuai arahan mahasiswa; alur Git Flow tetap dijalankan menggunakan branch `develop`, `feature/weeks-8-15-portfolio`, dan merge ke `main`.

| Item | Target | Status | Keterangan |
|---|---|---|---|
| Branching Model | `main`, `develop`, `feature/*` | **Selesai** | Branch `develop` dan `feature/weeks-8-15-portfolio` sudah dibuat dan di-push ke `origin`. |
| CI Minimal PR | `.github/workflows/ci.yml` | **Selesai** | Menjalankan `flutter analyze` dan `flutter test` otomatis pada event `pull_request`. |
| Audit & Checklist Review | [docs/review-checklist.md](docs/review-checklist.md) | **Selesai** | Memuat audit `git log`, perbaikan 3 commit lama, hasil 3 grep, dan template PR. |
| Evaluasi Review AI | [docs/ai-review-vs-keputusan.md](docs/ai-review-vs-keputusan.md) | **Selesai** | Memuat prompt review, 5 temuan AI, verifikasi bukti nyata, dan keputusan terima/tolak. |
| Peer Review Sejawat | Minimal 1 PR (`feature/*` -> `develop`) | **Di-skip** | Di-skip sesuai instruksi mahasiswa; commit konvensional dan merge tetap diterapkan. |

## Cara Menjalankan Project yang Direview

```bash
cd 07-week-7-clean-architecture/week7_clean_notes
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test
flutter run
```

## Refleksi

1. **Apa beda LGTM buta dengan approve yang bertanggung jawab? Apa risikonya bagi tim?**
   LGTM buta menyetujui PR hanya karena terlihat rapi sekilas tanpa memeriksa logika, batas layer, dan hasil test; sedangkan approve yang bertanggung jawab berarti reviewer sudah memeriksa kebenaran logika, edge case, kepatuhan arsitektur, serta memverifikasi `flutter analyze` dan `flutter test` lulus. Risikonya bagi tim adalah bug lolos ke `develop`/`main`, arsitektur cepat rusak, dan utang teknis menumpuk.
2. **Kapan komentar wajib berstatus request changes, dan kapan cukup saran?**
   Komentar wajib berstatus `Request changes` ketika ditemukan bug kebenaran (crash/null/data hilang), pelanggaran dependency rule (misalnya `domain` mengimpor `sqflite`/`flutter`), test gagal/tidak ada untuk jalur penting, atau celah keamanan (secret hardcoded). Cukup beri saran (*comment*) jika hanya menyangkut penamaan yang sedikit lebih jelas atau alternatif gaya penulisan yang tidak mengganggu arsitektur maupun kebenaran.
3. **Bagian mana dari review AI yang Anda tolak atau sederhanakan, dan mengapa?**
   Saran AI untuk membuat use case terpisah pada semua aksi CRUD sederhana (seperti `DeleteNoteUseCase` dan `SetDarkModeUseCase`) serta mengganti `async` dengan package DI `get_it` ditolak, karena `week7_clean_notes` sudah memakai Riverpod untuk DI dan operasi 1-baris tanpa aturan bisnis cukup dipanggil melalui interface repository agar tidak terjadi *over-engineering*.
4. **Satu hal konkret yang Anda perbaiki setelah review — apa dampaknya?**
   Menambahkan pengecekan format (`dart format --output=none --set-exit-if-changed .`) dan workflow CI `.github/workflows/ci.yml` setelah audit menemukan 18 file di `week7_clean_notes` belum terformat konsisten. Dampaknya, perdebatan soal spasi/indentasi pada code review bisa dihilangkan dan reviewer fokus ke logika serta arsitektur.

## Dokumentasi Pendukung

- Checklist Audit & Review: [docs/review-checklist.md](docs/review-checklist.md)
- AI Review vs Keputusan Final: [docs/ai-review-vs-keputusan.md](docs/ai-review-vs-keputusan.md)
- Panduan Screenshot: [screenshots/README.md](screenshots/README.md)
