# Week 12: Pengujian dan Jaminan Kualitas

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Skenario Pengujian & Cakupan

Melanjutkan project dari Minggu 11 di **`12-week-12-testing-quality-assurance/`** dengan penambahan suite pengujian komprehensif (Unit, Widget, Fake Repository, dan Integration Test) serta perbaikan regresi pada dialog tambah catatan (`_AddNoteDialog`).

### Temuan Bug Regresi yang Tertangkap oleh Widget Test
Saat menulis pengujian interaksi tambah catatan (`test/notes_qa_test.dart`), widget test mendeteksi `ChangeNotifier.debugAssertNotDisposed` pada `_showAddNoteDialog` (`notes_page.dart`) karena `titleController.dispose()` dan `bodyController.dispose()` dipanggil tepat setelah `showDialog` selesai di-`pop`, sebelum animasi penutupan dialog berakhir. Perbaikan dilakukan dengan mengekstrak `_AddNoteDialog` (`StatefulWidget`) agar controller di-`dispose()` pada lifecycle `State.dispose()`.

### Daftar Suite Pengujian (`24/24` Lulus)
1. **`test/notes_qa_test.dart`** (Unit & Widget QA):
   - Unit: `AddNote` menerima judul valid & trim spasi, menolak input kosong/spasi saja (kasus tepi), `GetNotes` meneruskan `LocalFailure` saat DB gagal tanpa mengubah error menjadi daftar kosong.
   - Widget: tampilan awal kosong, tampilan error + tombol `Coba lagi`, validasi judul kosong memunculkan SnackBar, serta tambah catatan valid tampil di daftar.
2. **`test/get_notes_test.dart` & `test/widget_test.dart`**: Unit test `GetNotes`, `AddNote`, `SyncNotes`, `NoteModel`, `format.dart`, serta render awal `MyApp`.
3. **`test/search_filter_test.dart`**: Unit & widget test pencarian catatan dan empty state.
4. **`test/ai_assistant_test.dart`**: Unit & widget test redaksi privasi PII, fallback lokal, dan `AiChatPage`.
5. **`test/performance_optimization_test.dart`**: Unit & widget test pagination `CachedPostsNotifier`, Stale-While-Revalidate, dan `RepaintBoundary`.
6. **`integration_test/app_test.dart`**: Alur end-to-end menambah catatan -> mencari query tak cocok -> reset pencarian.

## Cara Menjalankan

```bash
cd 12-week-12-testing-quality-assurance
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test --coverage
flutter test integration_test/app_test.dart -d <device_id>
```

## Hasil Verifikasi

- `dart format --output=none --set-exit-if-changed .`: **Formatted 43 files (0 changed)**.
- `flutter analyze`: **No issues found!** (ran in 8.7s).
- `flutter test --coverage`: **24/24 test lulus**, cakupan baris **`466/920` (`50.7%`)** pada `coverage/lcov.info`.
- `flutter test integration_test/app_test.dart -d emulator-5554`: **1/1 integration test lulus** pada emulator Android `Medium_Phone_API_37.0` (`emulator-5554`, `All tests passed!` dalam 9 detik).
  *(Catatan: perbaikan `kotlin.incremental=false` ditambahkan di `android/gradle.properties` untuk mengatasi konflik incremental cache Kotlin lintas drive `C:\` Pub Cache dan `D:\` workspace).*

## Refleksi

1. **Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?**
   Bug `ChangeNotifier.debugAssertNotDisposed` pada `_showAddNoteDialog` saat `TextEditingController` di-dispose sebelum animasi penutupan dialog selesai, serta potensi error repository berubah diam-diam menjadi daftar kosong jika tidak dicek melalui fake repository gagal.
2. **Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?**
   `NoteRepository`, `PostRepository`, `SettingsRepository`, `ApiKeyStore`, dan `AiRepository` perlu diganti dengan fake (`FakeNoteRepository`, `FakePaginatedPostRepository`, dll.). Fake membuat test deterministik tanpa bergantung pada koneksi internet, API key Gemini, maupun file SQLite perangkat.
3. **Apa perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?**
   Pengujian widget cepat memverifikasi state UI terisolasi (empty, error, validasi input form) dalam hitungan detik, sedangkan pengujian integrasi memverifikasi keterhubungan seluruh aplikasi (`MyApp`, `GoRouter`, `ProviderScope`, navigasi, dan beberapa interaksi berurutan) pada runner perangkat nyata.
