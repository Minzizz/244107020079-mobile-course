# Week 9: AI-Assisted Development / Vibe Coding

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Fitur yang Ditambahkan

Melanjutkan **`week7_clean_notes`** menjadi **`week9_clean_notes/`** dengan menambahkan fitur **Pencarian Catatan (Search Notes) + Empty State** menggunakan pendekatan *AI-assisted development* yang terverifikasi:

1. **Use Case Murni (`FilterNotes`)** di `lib/features/notes/domain/usecases/filter_notes.dart`:
   - Menyaring daftar catatan berdasarkan `title` dan `body` secara *case-insensitive* dan mengabaikan spasi di awal/akhir query.
   - Bebas dari import `flutter`, `dio`, `sqflite`, dan `shared_preferences`.
2. **State Pencarian di Presentation (`notes_providers.dart`)**:
   - `searchQueryProvider` (`SearchQueryNotifier`) menyimpan kata kunci pencarian.
   - `filteredNotesProvider` menggabungkan `notesProvider` dengan `FilterNotes`.
3. **UI Search Bar & Empty State (`notes_page.dart`)**:
   - Field pencarian (`Key('notes-search-field')`) dengan tombol bersihkan (`Key('notes-search-clear')`).
   - Empty state khusus saat query tidak cocok (`Tidak ada catatan yang cocok dengan "..."`) lengkap dengan tombol **Reset Pencarian**, terpisah dari empty state saat daftar catatan memang masih kosong.

## Ringkasan Prompt & Stack Teknologi

- **Prompt Inti:** Formula 5 slot (*Peran, Konteks, Tugas, Batas, Output*) dengan konteks terbatas pada layer `domain` + `presentation` tanpa secret/token (detail lengkap di [docs/ai-log.md](docs/ai-log.md)).
- **Stack Teknologi:** Flutter & Dart, `flutter_riverpod` (^3.5.0), `go_router`, `sqflite`, `shared_preferences`, `dio`.

## Cara Menjalankan

```bash
cd 09-week-9-ai-assisted-development/week9_clean_notes
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter run
```

## Hasil Verifikasi

- `dart format --output=none --set-exit-if-changed .`: **Formatted 33 files (0 changed)**.
- `flutter analyze`: **No issues found!** (ran in 12.9s).
- `flutter test`: **11/11 test lulus** (`6` test di `test/get_notes_test.dart`, `4` test unit+widget di `test/search_filter_test.dart`, `1` test di `test/widget_test.dart`).
- Log AI, temuan halusinasi/bug, dan tabel terima/tolak: [docs/ai-log.md](docs/ai-log.md).
- Panduan screenshot manual: [screenshots/README.md](screenshots/README.md).

## Refleksi

1. **Satu halusinasi AI apa yang Anda temukan dan bagaimana membuktikannya?**
   AI sempat menyarankan pemanggilan `noteRepositoryProvider.searchNotes(query)` yang sebenarnya tidak ada di `NoteRepository` (dibuktikan lewat pencarian pada `note_repository.dart` -> 0 hasil) serta menghasilkan filter awal *case-sensitive* yang gagal mencocokkan `'BELANJA'` dengan `'Belanja Bulanan'` (dibuktikan lewat unit test di `test/search_filter_test.dart`).
2. **Prompt mana yang paling membantu dan apa yang Anda ubah?**
   Prompt 5 slot yang menegaskan batas arsitektur (`presentation -> domain <- data`, jangan panggil SQLite dari widget) paling membantu. Perubahannya adalah mempersempit konteks hanya ke folder `features/notes/` dan meminta 3 skenario test sekaligus.
3. **Satu refactor apa yang Anda lakukan pada kode AI?**
   Memindahkan logika filter dari widget `NotesPage` ke use case murni `FilterNotes` di `domain/usecases/filter_notes.dart` serta memisahkan `searchQueryProvider` dan `filteredNotesProvider`.
4. **Keputusan terima/tolak mana yang paling sulit?**
   Menolak usulan `Timer` debounce pada `onChanged` dan `searchNotes` di SQLite; sekilas terlihat "best practice", namun untuk daftar catatan lokal yang sudah berada di memori justru menambah kompleksitas tanpa manfaat terukur.
