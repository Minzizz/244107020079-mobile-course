# Laporan Optimasi Performa — Week 11

## 1. Baseline & Hasil Profiling DevTools (`--profile`)

- **Target profiling:** Aplikasi Flutter Clean Notes (`11-week-11-performance-optimization/`) pada emulator Android `Medium_Phone_API_37.0` (`emulator-5554`, `x64 android`, Flutter `3.47.2`, Engine: `Impeller`).
- **Hasil Pengukuran DevTools (`flutter run --profile -d emulator-5554`):**
  - **Performance Tab (teramati di Flutter DevTools 2.60.0):** Frame pada jendela aktif (`frame 84–111`) seluruhnya memiliki *Frame Time (UI)* dan *Frame Time (Raster)* di kisaran **1–5 ms**, jauh di bawah garis budget **17 ms (60 FPS)** dengan rata-rata **47 FPS** (13 jank frame berasal dari transisi awal/cold start sebelum scroll).
  - **Memory Tab (teramati di Flutter DevTools 2.60.0):** Grafik memori stabil tanpa kebocoran saat scroll berulang (`RSS` stabil ~235–245 MB, alokasi Dart Heap ~10–20 MB).
  - **Pagination Live (`screenshots/01_posts_paginated_profile.png`):** Saat `PostsPage` di-scroll, halaman ke-2 (`item 16–30`) termuat bertahap tanpa menggagalkan frame render.
- *(Catatan: Pengukuran before-optimization pada DevTools tidak sempat direkam sebelum optimasi diterapkan; metrik di atas merupakan hasil verifikasi nyata sesudah optimasi.)*

## 2. Optimasi yang Diterapkan

| # | Area | Sebelum | Sesudah | Alasan Pemilihan |
|---|---|---|---|---|
| 1 | **Riverpod `.select()`** (`lib/main.dart`, `notes_page.dart`) | `ref.watch(settingsProvider)` dan `ref.watch(dirtyCountProvider)` | `ref.watch(settingsProvider.select((s) => s.value?.darkMode ?? false))` & `.select((s) => s.value ?? 0)` | Mencegah rebuild seluruh tree `MaterialApp.router` dan `AppBar` saat field lain di provider berubah. |
| 2 | **`RepaintBoundary` & Ekstraksi `const`** (`note_tile.dart`, `posts_page.dart`) | `NoteTile` langsung merender `Card` dan container badge inline | Dibungkus `RepaintBoundary`, badge diekstrak ke `const _DirtyBadge()`, item post ke `const _PostTile` | Mengisolasi lapisan raster/paint tiap item list agar scroll cepat tidak me-repaint item yang tidak berubah. |
| 3 | **Pagination & Stale-While-Revalidate** (`post_repository_impl.dart`, `posts_providers.dart`, `posts_page.dart`) | Fetch penuh lalu `.take(20)` di klien; `ListView.separated` statis | Query `_page` & `_limit=15`, `ScrollController` dengan `dispose()`, `ListView.builder`, cache SQLite page 1 | Mengurangi ukuran payload jaringan awal, menampilkan cache lokal instan, dan memuat halaman berikutnya hanya saat mendekati akhir scroll (`maxScrollExtent - 200`). |
| 4 | **Jaringan & Memori** (`http_client.dart`, `main.dart`) | Dio tanpa `Accept-Encoding: gzip` & retry; imageCache default | Tambah header `Accept-Encoding: gzip`, `RetryInterceptor` (maks. 2x timeout/connection error), dan `imageCache.maximumSizeBytes = 50 MB` | Memperkecil ukuran transfer JSON dan membatasi tekanan memori. |

## 3. Verifikasi Otomatis

- `flutter analyze`: **No issues found!**
- `flutter test`: **18/18 test lulus** (termasuk `test/performance_optimization_test.dart` yang menguji pagination, SWR fallback saat offline/error, dan keberadaan `RepaintBoundary` pada `NoteTile`).
