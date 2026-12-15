# Temuan Audit Performa — Week 11

Hasil pemeriksaan statis kode sumber sebelum optimasi (`10-week-10-ai-feature-integration` -> `11-week-11-performance-optimization`):

1. **Rebuild `MaterialApp.router` berlebih di `lib/main.dart`:**
   - `MyApp.build` sebelumnya memanggil `ref.watch(settingsProvider).value?.darkMode ?? false`, sehingga perubahan properti lain pada `AppSettings` (`lastOpenedAt`) tetap memicu rebuild root `MaterialApp.router`.
2. **Watch seluruh state `dirtyCountProvider` di `NotesPage` & item tanpa `RepaintBoundary`:**
   - `NoteTile` belum membungkus `Card` dengan `RepaintBoundary`, dan badge `'belum tersinkron'` belum diekstrak menjadi `const` widget terpisah (`_DirtyBadge`).
3. **Daftar `PostsPage` memuat payload sekaligus tanpa pagination & belum memiliki retry interceptor:**
   - `PostRepositoryImpl.refreshRemotePosts` mengambil list penuh lalu memotong `.take(20)` di klien, dan `PostsPage` belum mendukung infinite scroll pagination (`_page`, `_limit`, `ScrollController` + `dispose()`).
4. **Batas memcache gambar belum dikonfigurasi:**
   - `PaintingBinding.instance.imageCache.maximumSizeBytes` masih memakai default bawaan tanpa pembatasan eksplisit.

> **Keterbatasan Profiling Dinamis:** Pada lingkungan pengerjaan saat ini belum tersedia perangkat Android atau emulator aktif (`flutter devices` hanya mendeteksi Windows, Chrome, dan Edge), sehingga pengukuran Flame Chart `--profile` dan Heap Snapshot DevTools pada perangkat Android belum dijalankan dan belum dicantumkan sebagai angka metrik palsu.
