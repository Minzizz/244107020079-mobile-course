# AI Log — Week 9 (Search & Empty State)

Catatan workflow *AI-assisted development* (`Prompt -> Generate -> Verify -> Test -> Refactor -> Explain`) untuk penambahan fitur pencarian catatan pada `week9_clean_notes`.

## 1. Prompt 5 Slot + Konteks Tersanitasi

```text
Peran: senior Flutter dev
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod 3 (Notifier/AsyncNotifier), SQLite + Dio.
Folder fitur notes:
- lib/features/notes/domain/{entities/note.dart, repositories/note_repository.dart, usecases/}
- lib/features/notes/presentation/{providers/notes_providers.dart, pages/notes_page.dart}
Jangan sertakan/ubah logika database di widget dan jangan sentuh layer data.
Tugas: tambahkan fitur search judul & isi catatan (case-insensitive) + empty state saat query tidak cocok.
Batas: jangan ubah arsitektur, gunakan use case murni di domain, maksimal 80 baris per perubahan widget.
Output: kode use case + provider + UI + 3 test case + cara uji.
```

## 2. Ringkasan Output Awal AI & Halusinasi / Bug yang Ditemukan

Pada draf awal AI, ditemukan dua masalah yang harus diverifikasi sebelum diterima:
1. **Bug logika (case-sensitive & tidak trim):** Draf awal menulis `notes.where((n) => n.title.contains(query)).toList()`, sehingga pencarian `'belanja'` gagal mencocokkan `'Belanja Bulanan'` dan spasi `' belanja '` menghasilkan daftar kosong.
   - **Bukti via test:** Unit test `FilterNotes` (`test/search_filter_test.dart`) dengan input `'  BELANJA '` dan target `'Belanja Bulanan'` membuktikan perlunya `.trim().toLowerCase()`.
2. **Pelanggaran layer / method fiktif:** Draf review AI sempat mengusulkan pemanggilan `ref.read(noteRepositoryProvider).searchNotes(query)` langsung dari `NotesPage.onChanged` dengan method `searchNotes` yang tidak ada pada `NoteRepository`.
   - **Bukti via grep / compile check:** `Select-String -Path lib/features/notes/domain/repositories/note_repository.dart -Pattern "searchNotes"` menghasilkan 0 baris; method tersebut tidak pernah didefinisikan.

## 3. Verifikasi 6 Langkah & Refactor

1. **Baca tiap baris:** Logika filter dipindahkan ke `lib/features/notes/domain/usecases/filter_notes.dart` (`FilterNotes`).
2. **Cek import:** `domain/` dan `core/` tetap bebas dari `flutter`, `dio`, `sqflite`, `shared_preferences`.
3. **Cek API:** Menggunakan `Notifier<String>` (`SearchQueryNotifier`) sesuai `flutter_riverpod: ^3.5.0` yang terpasang di `pubspec.yaml`.
4. **Static analysis & format:** Dijalankan `flutter analyze` dan `dart format --output=none --set-exit-if-changed .`.
5. **Unit & Widget Test:** Ditambahkan 3 unit test (`FilterNotes`) dan 1 widget test alur pencarian + empty state di `test/search_filter_test.dart`.
6. **Controller lifecycle:** `_searchController` di-`dispose()` dengan benar di `_NotesPageState.dispose()`.

## 4. Tabel Usulan AI vs Keputusan Final

| # | Usulan AI | Keputusan | Alasan Teknis & Bukti |
|---|---|---|---|
| 1 | Membuat widget input search langsung di `NotesPage` dengan state lokal `setState(() => _query = v)` dan filter di dalam `build()`. | **Terima + Refactor** | Search bar tetap di `NotesPage`, tetapi state dipindah ke `searchQueryProvider` dan logika filter diekstrak ke use case murni `FilterNotes` agar bisa di-unit-test tanpa widget. |
| 2 | Menambahkan method `searchNotes(String q)` di `NoteRepository` dengan query `LIKE %q%` SQLite setiap kali mengetik. | **Ditolak** | Catatan sudah dimuat di `notesProvider`; memanggil SQLite pada tiap ketukan tombol menambah overhead I/O dan membuat widget test membutuhkan mock query tambahan tanpa manfaat nyata untuk skala catatan lokal. |
| 3 | Mengusulkan `Debounce` 300ms dengan `Timer` manual pada `onChanged` untuk filter in-memory. | **Ditolak (disederhanakan)** | Filter in-memory di `FilterNotes` berjalan sinkron dalam hitungan mikrodetik; menambah `Timer` justru memperumit pembatalan timer dan test widget. |
| 4 | Memisahkan empty state "query tidak cocok" dari empty state "belum ada catatan" + tombol `Reset Pencarian`. | **Diterima** | Memberi umpan balik yang jelas bagi pengguna ketika daftar asli tidak kosong tetapi filter menghasilkan 0 item; diuji pada `test/search_filter_test.dart`. |

## 5. Prompt Review AI pada Kode Search

```text
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.
```

Hasil verifikasi:
- **Temuan 1 (Diterima & Diperbaiki):** Pastikan `_searchController.dispose()` dipanggil di `dispose()` agar tidak terjadi memory leak controller.
- **Temuan 2 (Diterima):** Pastikan pencarian juga memeriksa `note.body`, bukan hanya `note.title`, agar catatan tetap mudah ditemukan.
- **Temuan 3 (Ditolak):** Saran memecah search bar menjadi `SearchBarWidget` di file terpisah dengan 1 parameter callback ditolak karena baru dipakai di satu halaman dan masih di bawah batas ukuran widget yang wajar.
