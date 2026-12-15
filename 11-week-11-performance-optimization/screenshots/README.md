# Screenshots Week 11

Jalankan aplikasi pada perangkat/emulator Android dengan `flutter run --profile`, buka Flutter DevTools, lalu simpan screenshot ke folder ini:

1. `before-profile.png` — Flame Chart & Frame Chart DevTools sebelum optimasi saat scroll cepat daftar catatan & posts.
2. `after-profile.png` — Flame Chart & Frame Chart DevTools setelah optimasi (`const`, `RepaintBoundary`, `.select()`, pagination).
3. `memory-snapshot.png` — Perbandingan Heap Snapshot tab Memory setelah navigasi bolak-balik halaman daftar <-> detail 5x.
