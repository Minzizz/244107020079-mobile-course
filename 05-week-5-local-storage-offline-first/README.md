# Week 5: Local Storage & Offline First

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Tujuan

Membuat aplikasi **Offline Notes** di Flutter yang tetap bisa membaca, menambah, mengubah, dan menghapus catatan tanpa koneksi internet, lalu menyinkronkannya saat online kembali.

## Fitur Utama

1. **Preferensi Lokal (`SharedPreferences`)**
   - Menyimpan pengaturan tema gelap/terang (`dark_mode`) dan waktu terakhir aplikasi dibuka (`last_opened_at`) lewat `PrefsRepository`.
2. **CRUD Catatan Lokal (`sqflite`)**
   - Menambah, melihat, mengedit, dan menghapus catatan di SQLite (`lib/data/repositories/note_repository.dart`), diurutkan berdasarkan `updated_at DESC`.
   - Widget `NoteTile` menampilkan badge `belum tersinkron` jika `dirty == true`.
   - Halaman detail catatan (`/note/:id`) menggunakan `GoRouter` dan membaca data langsung dari `NoteRepository` lewat `noteDetailProvider`.
3. **Offline-First: Cache-First & Antrean Sync (`lib/data/sync.dart`)**
   - **Cache-First Posts:** Membaca data cache dari tabel `cached_posts` terlebih dahulu agar halaman langsung tampil meski offline, lalu memperbarui data dari `GET /posts` (JSONPlaceholder) di background saat online.
   - **Dirty Flag & `syncNotes`:** Setiap catatan baru atau yang diubah ditandai `dirty = 1` dan dihitung pada badge antrean di AppBar. Saat `syncNotes` dijalankan dalam kondisi online, catatan disimulasikan terkirim lalu `markAllSynced()` mengubah `dirty = 0`.
   - **Toggle `forceOffline`:** Simulasi mode offline langsung dari AppBar atau halaman Pengaturan untuk memudahkan pengujian.

## Aturan Konflik Sync

Aplikasi memakai aturan **last-write-wins** berdasarkan field `updated_at` (ISO-8601). Jika catatan yang sama diubah secara lokal dan di server, versi dengan `updated_at` paling baru yang dipertahankan saat sinkronisasi.

## Stack Teknologi

- Flutter & Dart
- `flutter_riverpod` (state management & `AsyncValue`)
- `shared_preferences` (key-value preferences)
- `sqflite` & `path` (database SQLite lokal)
- `dio` (HTTP client untuk cache-first `GET /posts`)
- `go_router` (navigasi `/`, `/note/:id`, `/posts`, `/settings`)

## AI Verification Checklist

Laporan lengkap perbandingan storage dan prompt AI ada di [docs/ai_challenge.md](docs/ai_challenge.md). Ringkasan verifikasi:
- Daftar catatan tidak disimpan di `SharedPreferences`, melainkan di SQLite (`sqflite`) karena berupa koleksi data yang butuh sorting dan filter `dirty`.
- Skema tabel `notes` menyertakan kolom `dirty` dan `updated_at` untuk mendukung antrean sync.
- Klaim real-time stream hanya berlaku bawaan di `Drift`/`Hive`; di `sqflite`, pembaruan UI ditangani dengan `ref.invalidateSelf()` pada `NotesNotifier`.
- Dipilih kombinasi `SharedPreferences` + `sqflite` karena lebih ringan disiapkan tanpa `build_runner` dibanding `Drift`.

## Refleksi

1. **Mengapa daftar catatan tidak boleh disimpan di SharedPreferences?**
   `SharedPreferences` hanya cocok untuk key-value kecil dan membaca seluruh isi XML/plist ke memori sekaligus. Jika dipakai untuk daftar catatan yang terus bertambah, performanya akan melambat, tidak bisa query/sort langsung (harus parse seluruh JSON string setiap kali baca), dan rawan corrupt jika penulisan gagal di tengah jalan.
2. **Kapan cache-first cukup, dan kapan butuh strategi lain (misal network-first)?**
   `Cache-first` cocok untuk data yang boleh sedikit tertinggal seperti daftar artikel, berita, atau referensi statis agar UI terbuka cepat meski sinyal lemah. Untuk data yang harus selalu akurat saat itu juga (seperti harga saham, saldo rekening, atau stok tiket real-time), diperlukan `network-first` supaya pengguna tidak melihat data usang.
3. **Bagaimana dirty flag berubah menjadi antrean sync tanpa memblokir UI? Kapan tabel outbox terpisah perlu?**
   `dirty = 1` cukup dicatat cepat ke SQLite lokal saat user menyimpan catatan, sedangkan proses upload (`syncNotes`) berjalan asinkron di belakang/saat user menekan sync sehingga UI tetap responsif. Tabel *outbox* terpisah diperlukan ketika operasi tidak hanya sekadar menyimpan state terakhir (misalnya perlu mencatat urutan aksi `CREATE` -> `UPDATE` -> `DELETE`, retry count per request, atau payload khusus per endpoint).
4. **Bagian mana dari rekomendasi AI yang ditolak, dan mengapa?**
   Rekomendasi memakai `Drift` ditolak untuk skala proyek ini karena `Drift` mewajibkan setup `build_runner` dan generasi kode tambahan. Dengan `sqflite`, struktur tabel tetap rapi, mudah diuji lewat `FakeNoteRepository`, dan tidak menambah beban build.

## Cara Menjalankan

```bash
cd week5_offline_notes
flutter pub get
flutter analyze
flutter test
flutter run
```

## Hasil Verifikasi

- `flutter analyze`: **No issues found!**
- `flutter test`: **7 test lulus** (`6` unit/provider test di `test/note_test.dart` dan `1` widget test di `test/widget_test.dart`).
- Bukti screenshot disimpan di folder [screenshots/](screenshots/README.md).
