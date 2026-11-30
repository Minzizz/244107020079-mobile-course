# AI Challenge — Audit & Refactor Clean Architecture

Catatan pengerjaan AI Challenge untuk Modul 07 (Clean Architecture).

## 1. Prompt yang Dipakai

```text
Project Flutter saya: campus_notify (auth + FCM + daftar pengumuman).
Kondisi kini: folder lib/{data, providers, pages, messaging},
repository tercampur dengan implementasi, widget memanggil Dio langsung.
Tugas:
1. Usulkan struktur feature-first Clean Architecture
   (presentation/domain/data) untuk fitur auth + announcements.
2. Untuk tiap file lama, sebutkan tujuan barunya (pindah/pecah/hapus).
3. Tandai bagian yang over-engineering bila diterapkan ke CRUD sederhana,
   dan kapan use case benar-benar dibutuhkan vs repository langsung.
4. Tunjukkan wiring DI dengan Riverpod (tanpa package DI tambahan).
Jelaskan trade-off setiap keputusan.
```

## 2. Usulan Struktur vs Keputusan Final

Pada praktikum ini, saya memilih **merefactor project Week 5 (`week5_offline_notes`)** menjadi `week7_clean_notes` dengan pola feature-first (`notes`, `posts`, `settings`), lalu mengevaluasi usulan AI:

| Aspek / File | Usulan Awal AI | Keputusan Final | Alasan |
|---|---|---|---|
| **Interface & Implementasi Repository** | Dipisah: kontrak `abstract class` di `domain/repositories/`, implementasi di `data/repositories/`. | **Diterima** (`NoteRepository`, `PostRepository`, `SettingsRepository`). | Memenuhi *Dependency Inversion*; domain dan test tidak tergantung `sqflite`/`dio`/`shared_preferences`. |
| **Entity vs Model** | Entity murni di `domain/entities/`, Model dengan `fromMap`/`fromJson` di `data/models/`. | **Diterima** (`Note` vs `NoteModel`, `Post` vs `PostModel`). | Entity tetap steril dari detail SQLite/JSON. |
| **Use Case untuk semua operasi** | AI membuat use case untuk setiap operasi, termasuk `GetDarkMode`, `SetDarkMode`, `MarkOpenedNow`, `DeleteNote`, `GetNoteById`. | **Ditolak sebagian (disederhanakan)**. | Operasi 1 baris tanpa aturan bisnis (seperti `SettingsRepository.setDarkMode` atau `deleteNote`) cukup dipanggil notifier lewat repository langsung. Use case hanya dipakai untuk operasi yang punya aturan/orkestrasi (`AddNote` validasi judul, `SyncNotes` cek offline + dirty count, `GetNotes`, `GetCachedPosts`). |
| **Helper infrastruktur (`database.dart`, `http_client.dart`)** | Ditaruh di `lib/core/`. | **Dipindah ke `lib/infrastructure/`**. | Supaya `lib/core/` benar-benar murni Dart (`failures.dart`, `format.dart`) dan lolos pemeriksaan grep sterilitas `domain`/`core`. |
| **DI dengan Riverpod** | Pakai provider Riverpod tanpa `get_it`. | **Diterima** (wiring di `*_providers.dart`). | Sudah bawaan project, mudah di-override dengan `FakeNoteRepository` saat unit/widget test. |

## 3. Pemetaan File Lama -> Struktur Baru (`week5_offline_notes` -> `week7_clean_notes`)

| File Lama (`week5_offline_notes`) | Status / Tujuan Baru (`week7_clean_notes`) |
|---|---|
| `lib/data/local/note.dart` | Dipecah: `features/notes/domain/entities/note.dart` (entity) + `features/notes/data/models/note_model.dart` (mapping) |
| `lib/data/local/db.dart` | Dipindah ke `lib/infrastructure/database.dart` |
| `lib/data/repositories/note_repository.dart` | Dipecah: `domain/repositories/note_repository.dart` (interface) + `data/repositories/note_repository_impl.dart` |
| `lib/data/sync.dart` | Dipecah: `SyncNotes` use case (`notes/domain`), `Post`/`PostModel`/`PostRepositoryImpl` (`features/posts/`), dan `http_client.dart` (`infrastructure/`) |
| `lib/data/prefs.dart` | Dipecah ke fitur `settings`: `AppSettings`, `SettingsRepository`, `SettingsRepositoryImpl` |
| `lib/data/providers.dart` | Dipecah ke provider tiap fitur (`notes_providers.dart`, `posts_providers.dart`, `settings_providers.dart`) |
| `lib/widgets/note_tile.dart` | Dipindah ke `features/notes/presentation/widgets/note_tile.dart` + formatting tanggal diekstrak ke `lib/core/format.dart` |
| `lib/pages/*.dart` | Dipindah ke `features/<fitur>/presentation/pages/` |

## 4. Verifikasi Checklist AI

- [x] Interface repository tinggal di `domain/repositories/` dan implementasi di `data/repositories/`.
- [x] `domain/` dan `core/` bebas dari import `flutter`, `dio`, `sqflite`, `shared_preferences`.
- [x] Use case tidak dibuat berlebihan untuk CRUD 1 baris di `settings`.
- [x] Entity bebas `toMap`/`fromMap`/`toJson`.
- [x] Wiring DI terpusat di `*_providers.dart`; widget tidak memanggil `RepositoryImpl()` atau `Dio()` langsung.
