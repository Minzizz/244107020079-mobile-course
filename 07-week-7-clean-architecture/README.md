# Week 7: Clean Architecture

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Tujuan

Merefactor project **Week 5 (`week5_offline_notes`)** menjadi arsitektur **Clean Architecture (feature-first)** di `week7_clean_notes/`, memisahkan layer `presentation`, `domain`, dan `data` untuk fitur `notes`, `posts`, dan `settings` dengan perilaku aplikasi yang tetap sama.

## Diagram Layer & Arah Dependensi

```text
presentation (pages, widgets, riverpod providers)
      |
      v  bergantung ke
domain (entities, repository interfaces, usecases, failures)
      ^
      |  diimplementasikan oleh
data (models, repository impl) + infrastructure (sqflite, dio)
```

Aturan dependensi (*dependency rule*): arah dependensi selalu mengarah ke `domain`. Layer `domain` dan `core` tidak mengimpor Flutter, Dio, sqflite, maupun SharedPreferences sehingga logika bisnis bisa di-unit-test murni.

## Audit Layer Project Sebelum Refactor (`week5_offline_notes`)

| File Lama | Layer | Temuan Masalah |
|---|---|---|
| `lib/data/local/note.dart` | domain + data | Entity `Note` bercampur dengan mapping SQLite `toMap`/`fromMap`. |
| `lib/data/repositories/note_repository.dart` | data | Tidak ada interface terpisah di `domain`; exception langsung naik ke notifier. |
| `lib/data/sync.dart` | domain + data + presentation | `Post` model, query SQLite `cached_posts`, HTTP `Dio`, `syncNotes`, dan Riverpod notifier berada di satu file. |
| `lib/widgets/note_tile.dart` | presentation | Formatting tanggal (`_formatTimestamp`) menempel di widget UI. |
| `lib/pages/notes_page.dart` | presentation | Memanggil `syncNotes(ref.read(noteRepositoryProvider))` langsung dan menampilkan raw `$err`. |

## Fitur Utama

1. **Fitur `notes`**
   - `domain/`: `Note` entity, abstraksi `NoteRepository` (mengembalikan Dart record dengan `Failure?`), use case `GetNotes`, `AddNote` (validasi judul kosong), dan `SyncNotes` (cek `forceOffline` + `countDirty` + `markAllSynced`).
   - `data/`: `NoteModel` (`toMap`/`fromMap`/`toEntity`) dan `NoteRepositoryImpl`.
   - `presentation/`: `notes_providers.dart` (wiring DI + notifier), `NoteTile`, `NotesPage`, dan `NoteDetailPage`.
2. **Fitur `posts` (Cache-First)**
   - `domain/`: `Post` entity, `PostRepository` interface, `GetCachedPosts` use case.
   - `data/`: `PostModel` dan `PostRepositoryImpl` (Dio + SQLite `cached_posts`).
   - `presentation/`: `posts_providers.dart` dan `PostsPage`.
3. **Fitur `settings`**
   - `domain/`: `AppSettings` entity dan `SettingsRepository` interface (tanpa use case 1-baris yang berlebihan; notifier langsung memakai interface repository).
   - `data/`: `SettingsRepositoryImpl` (`SharedPreferences`).
   - `presentation/`: `settings_providers.dart` dan `SettingsPage`.
4. **Core & Infrastructure**
   - `lib/core/failures.dart` & `lib/core/format.dart` (pure Dart: `Failure`, `formatTimestamp`, `sanitizeRoute`, `cleanErrorMessage`).
   - `lib/infrastructure/database.dart` & `lib/infrastructure/http_client.dart`.

## Stack Teknologi

- Flutter & Dart
- `flutter_riverpod` (DI + state management)
- `go_router` (`/`, `/note/:id`, `/posts`, `/settings`)
- `sqflite` & `path`
- `shared_preferences`
- `dio`

## Bukti Verifikasi Dependency Rule (Sterilitas Grep)

1. **Presentation steril dari data mentah (`Dio(|openDatabase|getDatabasesPath|FlutterSecureStorage|SharedPreferences\.getInstance|jsonDecode` di `lib/features/*/presentation`):** **0 hasil**
2. **Domain & Core steril dari framework/package (`import 'package:flutter|dio|sqflite|firebase|shared_preferences` di `lib/features/*/domain`, `lib/core`):** **0 hasil**
3. **Pages & Widgets bebas instansiasi manual (`Repository(|RepositoryImpl(|Dio\(BaseOptions|DateFormat|\.toIso8601String` di `pages`/`widgets`):** **0 hasil**

## Refleksi

1. **Mengapa interface repository harus tinggal di domain, bukan di data? Apa yang rusak bila dibalik?**
   Jika interface tinggal di `data`, maka `domain` (use case & entity) ikut bergantung ke layer `data` yang mengenal `sqflite`/`dio`. Akibatnya *Dependency Inversion* terbalik: setiap perubahan library database atau paket HTTP bisa merembet ke logika bisnis, dan domain tidak bisa diuji murni tanpa dependensi eksternal.
2. **Kapan use case benar-benar dibutuhkan, dan kapan repository langsung ke notifier sudah cukup?**
   Use case dibutuhkan saat ada aturan bisnis, validasi, atau orkestrasi beberapa langkah (seperti `AddNote` yang memvalidasi judul tidak kosong atau `SyncNotes` yang mengecek mode offline + jumlah `dirty` sebelum sync). Jika operasi hanya meneruskan 1 baris ke repository tanpa aturan tambahan (seperti `setDarkMode` pada fitur `settings`), notifier cukup memanggil `SettingsRepository` langsung.
3. **Apa biaya over-engineering (use case per CRUD satu-baris) bagi tim kecil? Kapan biayanya sepadan?**
   Untuk tim kecil atau aplikasi sederhana, membuat kelas use case untuk setiap operasi CRUD 1-baris hanya menambah banyak file boilerplate, memperpanjang navigasi kode saat debugging, dan memperlambat pengembangan fitur. Biayanya baru sepadan pada aplikasi besar dengan banyak tim, aturan bisnis kompleks yang sering berubah, atau saat satu use case dipakai ulang oleh beberapa UI berbeda.
4. **Bagian mana dari usulan AI yang ditolak atau disederhanakan, dan mengapa?**
   Usulan AI untuk membuat use case terpisah pada setiap aksi sederhana (termasuk `settings` dan `deleteNote`) disederhanakan agar tidak over-engineering. Selain itu, helper `database.dart` dan `http_client.dart` dipindah dari `lib/core/` ke `lib/infrastructure/` agar folder `lib/core/` tetap murni Dart dan bersih saat dicek dengan grep sterilitas.

## Cara Menjalankan

```bash
cd week7_clean_notes
flutter pub get
flutter analyze
flutter test
flutter run
```

## Hasil Verifikasi

- Tiga pemeriksaan sterilitas grep: **0 temuan**.
- `flutter analyze`: **No issues found!**
- `flutter test`: **7 test lulus** (`6` unit test murni di `test/get_notes_test.dart` + `1` widget test di `test/widget_test.dart`).
- Catatan AI Challenge: [docs/ai_challenge.md](docs/ai_challenge.md)
- Panduan screenshot before/after: [screenshots/README.md](screenshots/README.md)
