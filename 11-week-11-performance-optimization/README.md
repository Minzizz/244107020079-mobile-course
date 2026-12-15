# Week 11: Optimasi Performa

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Ringkasan Optimasi

Melanjutkan project dari Minggu 10 menjadi **`11-week-11-performance-optimization/`** dengan 4 kelompok optimasi terukur:

1. **Mengurangi Widget Rebuild (`Riverpod .select` & `const`)**:
   - `MyApp` (`lib/main.dart`) memakai `ref.watch(settingsProvider.select((s) => s.value?.darkMode ?? false))` agar perubahan timestamp `lastOpenedAt` tidak me-rebuild `MaterialApp.router`.
   - `NotesPage` memakai `.select((s) => s.value ?? 0)` untuk `dirtyCountProvider`.
   - Badge `_DirtyBadge` (`note_tile.dart`) dan `_PostTile` (`posts_page.dart`) diekstrak menjadi `const` widget terpisah.
2. **Isolasi Paint (`RepaintBoundary`)**:
   - Setiap item `NoteTile` dan `_PostTile` dibungkus `RepaintBoundary` agar proses scroll tidak memicu repaint di seluruh layar.
3. **Pagination + Stale-While-Revalidate + `ListView.builder`**:
   - `PostRepositoryImpl` dan `CachedPostsNotifier` mendukung query bertahap (`_page` & `_limit = 15`), langsung menampilkan cache SQLite lalu merevalidasi halaman 1 di background, dan memuat halaman berikutnya saat mendekati batas scroll (`ScrollController` + `dispose()`).
4. **Optimasi Jaringan & Memori**:
   - `createJsonPlaceholderDio()` menambahkan header `Accept-Encoding: gzip` serta `RetryInterceptor` (maks. 2x retry untuk timeout/connection error).
   - `PaintingBinding.instance.imageCache.maximumSizeBytes` dibatasi ke `50 MB`.

## Cara Menjalankan

```bash
cd 11-week-11-performance-optimization
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter run --profile
```

## Hasil Verifikasi

- `dart format --output=none --set-exit-if-changed .`: **Formatted 41 files (0 changed)**.
- `flutter analyze`: **No issues found!**.
- `flutter test`: **18/18 test lulus** (termasuk 3 test baru di `test/performance_optimization_test.dart` untuk pagination, SWR fallback, dan `RepaintBoundary`).
- Temuan audit & keterbatasan profiling: [docs/performance-findings.md](docs/performance-findings.md).
- Laporan optimasi: [docs/performance-report.md](docs/performance-report.md).
- Panduan screenshot DevTools `--profile`: [screenshots/README.md](screenshots/README.md).

## Refleksi

1. **Optimasi mana yang memberikan dampak terbesar dan mengapa?**
   Kombinasi pagination (`_page`, `_limit=15`) dengan `ListView.builder` dan cache Stale-While-Revalidate, karena langsung memangkas ukuran payload jaringan awal, menghilangkan jeda layar kosong saat membuka `PostsPage`, dan hanya merender item di viewport.
2. **Bagaimana Anda memverifikasi bahwa optimasi benar-benar bekerja (bukan placebo)?**
   Secara logika dan perilaku diuji lewat `test/performance_optimization_test.dart` (memastikan cache tampil sebelum fetch remote dan halaman berikutnya hanya diambil saat `loadNextPage()` dipanggil) serta `flutter analyze` bersih; untuk verifikasi frame time/jank nyata diperlukan `flutter run --profile` pada perangkat/emulator Android dengan DevTools Flame Chart.
3. **Trade-off apa yang Anda hadapi (misalnya kompleksitas kode vs performa)?**
   Pagination di `CachedPostsNotifier` menambah state (`PostsFeedState` dengan `page`, `hasMore`, `isLoadingMore`) serta kebutuhan `ScrollController` + `dispose()` di `PostsPage`, sehingga kode state sedikit lebih panjang dibanding `AsyncNotifier<List<Post>>` sederhana.
4. **Kapan sebaiknya optimasi premature dihindari?**
   Saat fitur belum stabil, jumlah data masih sangat kecil (puluhan item), atau belum ada bukti bottleneck dari profiler—karena abstraksi caching/pagination yang terlalu dini justru menyulitkan debugging tanpa dampak nyata bagi pengguna.
