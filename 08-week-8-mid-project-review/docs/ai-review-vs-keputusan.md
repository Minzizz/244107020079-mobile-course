# AI Review vs Keputusan Final — Week 8

Evaluasi hasil review awal dari AI coding assistant terhadap kode `07-week-7-clean-architecture/week7_clean_notes/`.

## 1. Prompt yang Dipakai

```text
Review project Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod, GoRouter, SQLite + Dio.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran)
+ alasan + usulan potongan kode perbaikan.
```

## 2. Output Awal AI & Tabel Keputusan Final

| # | Temuan AI | Level | Verifikasi Bukti Nyata | Keputusan Final | Alasan Teknis |
|---|---|---|---|---|---|
| 1 | `NoteDetailPage._save` mengembalikan `return;` secara diam-diam saat judul kosong, berbeda dengan `AddNote` yang memberi pesan validasi `LocalFailure`. | **Blocker / Bug Kebenaran** | **Terbukti.** Pada `note_detail_page.dart` baris 29–31: `if (title.isEmpty) return;` dan `NotesNotifier.updateNote` langsung memanggil `noteRepositoryProvider.updateNote` tanpa use case validasi. | **Diterima** (ditindaklanjuti di PR berikutnya). | Inkonsistensi aturan bisnis antara tambah dan ubah catatan membuat pengguna bingung saat menekan tombol simpan dengan judul kosong. |
| 2 | `SettingsPage` / `NotesPage` belum menampilkan validasi format di CI dan 18 file belum mengikuti `dart format`. | **Saran** | **Terbukti.** Saat menjalankan `dart format --output=none --set-exit-if-changed .` di `week7_clean_notes`, keluar status non-zero dengan 18 file terdeteksi `Changed`. | **Diterima** (ditangani dengan `.github/workflows/ci.yml`). | Memindahkan urusan formatting ke CI mencegah perdebatan style saat peer review manusia. |
| 3 | `widget_test.dart` baru menguji tampilan awal `NotesPage`, belum menguji alur interaksi (menambah catatan gagal saat judul kosong, membuka detail, dan halaman `PostsPage`). | **Saran** | **Terbukti.** `test/widget_test.dart` hanya memiliki 1 `testWidgets` yang mengecek teks awal `'Offline Notes'`, `'Clean Architecture'`, dan `'belum tersinkron'`. | **Diterima** (dijadwalkan penambahan skenario test pada Week 12). | Menjaga perilaku UI tetap terlindungi saat refactor atau penambahan fitur di paruh kedua semester. |
| 4 | AI menyarankan membuat `DeleteNoteUseCase`, `GetNoteByIdUseCase`, dan `SetDarkModeUseCase` untuk membungkus semua metode repository agar seragam. | **Saran** | **Dicek di codebase.** `deleteNote`, `getNoteById`, dan `setDarkMode` hanya memanggil 1 baris ke repository tanpa validasi atau orkestrasi tambahan. | **Ditolak.** | Melanggar prinsip hindari *over-engineering* (sesuai refleksi Week 7): use case hanya dibuat jika ada aturan bisnis atau orkestrasi multi-langkah. |
| 5 | AI menyarankan mengganti DI Riverpod dengan `get_it` + `injectable` agar pemisahan layer lebih eksplisit. | **Saran** | **Dicek di `pubspec.yaml` & `*_providers.dart`.** Seluruh DI sudah tertata di `notes_providers.dart`, `posts_providers.dart`, `settings_providers.dart` dan mudah di-override pada `ProviderScope`. | **Ditolak.** | Menambah `get_it` dan code-generation hanya menambah kompleksitas build tanpa keuntungan nyata dibanding `ProviderScope.overrides` bawaan Riverpod. |

## 3. Verifikasi Checklist

- [x] Minimal 2 temuan AI terbukti benar dengan bukti konkret (Temuan #1, #2, #3).
- [x] Minimal 1 temuan AI ditolak dengan alasan teknis tertulis (Temuan #4 dan #5).
- [x] Tidak ada saran AI yang melanggar *dependency rule* (`domain` tetap steril dari `flutter`, `dio`, `sqflite`).
- [x] Hasil `flutter analyze` dan `flutter test` tercatat pada [README.md](../README.md).
