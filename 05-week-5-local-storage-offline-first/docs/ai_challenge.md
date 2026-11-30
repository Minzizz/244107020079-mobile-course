# AI Challenge — Perbandingan Local Storage Flutter

Catatan pengerjaan AI Challenge untuk Modul 05 (Local Storage & Offline First).

## 1. Prompt yang Dipakai

```text
Aplikasi Flutter Offline Notes: CRUD catatan + preferensi tema.
Bandingkan SharedPreferences, Hive, sqflite (SQLite), dan Drift
untuk dua kebutuhan ini. Requirements:
- Kriteria: kompleksitas query, kebutuhan relasi, reaktivitas (stream),
  type-safety, ukuran boilerplate, dan kemudahan testing.
- Beri rekomendasi final: mana untuk preferensi, mana untuk catatan,
  beserta alasannya dalam 1 tabel.
- Tunjukkan skema tabel/kotak untuk 1000+ catatan.
Jelaskan trade-off setiap pilihan.
```

## 2. Tabel Perbandingan Storage

| Kriteria | SharedPreferences | Hive | sqflite (SQLite) | Drift |
|---|---|---|---|---|
| **Kompleksitas query** | Tidak ada query (key-value) | Terbatas (filter manual di Dart) | Tinggi (SQL penuh, `ORDER BY`, `WHERE`, `COUNT`) | Sangat tinggi (SQL + Dart query builder) |
| **Kebutuhan relasi** | Tidak mendukung | Manual (simpan ID saja) | Mendukung penuh (`FOREIGN KEY`, `JOIN`) | Mendukung penuh & tervalidasi |
| **Reaktivitas (Stream)** | Tidak ada | Ada (`watch()` per box) | Tidak bawaan (di-handle lewat Riverpod invalidate) | Bawaan (`watch()` otomatis saat tabel berubah) |
| **Type-safety** | Rendah (getString/getBool manual) | Menengah (butuh `TypeAdapter`) | Menengah (konversi `Map<String, Object?>`) | Tinggi (compile-time checked) |
| **Ukuran boilerplate** | Sangat kecil | Sedang (setup box + adapter / build_runner) | Sedang (SQL string + `fromMap`/`toMap`) | Agak besar (setup `build_runner` + codegen) |
| **Kemudahan testing** | Mudah (`setMockInitialValues`) | Cukup mudah (temp directory) | Mudah jika lewat repository + `FakeNoteRepository` | Mudah (in-memory database) |

## 3. Rekomendasi & Trade-off

| Kebutuhan | Pilihan | Alasan |
|---|---|---|
| **Preferensi (tema gelap, `last_opened_at`)** | `SharedPreferences` | Datanya cuma 1–2 nilai sederhana, dibaca cepat, tidak butuh query atau relasi. |
| **Catatan & Cache Posts (1000+ item)** | `sqflite` | Mendukung sorting `updated_at DESC`, filter `WHERE dirty = 1`, dan `COUNT(*)` tanpa memuat semua record ke RAM. |

**Trade-off singkat:**
- `SharedPreferences` ringan, tapi tidak cocok untuk koleksi data karena membaca/menulis seluruh file sekaligus.
- `Hive` cepat dan minim SQL, tapi kurang nyaman untuk sorting/agregasi data besar dan butuh codegen adapter.
- `Drift` paling aman dan reaktif dengan `Stream`, tapi setup `build_runner` dan kode generasinya agak berat untuk proyek skala kecil seperti codelab ini.
- `sqflite` butuh `fromMap`/`toMap` manual dan `ref.invalidate` di Riverpod agar UI ter-update, tapi langsung jalan tanpa codegen dan sudah sangat cukup untuk offline notes.

## 4. Skema Tabel untuk 1000+ Catatan (`sqflite`)

```sql
CREATE TABLE notes(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  updated_at TEXT NOT NULL,
  dirty INTEGER NOT NULL DEFAULT 0
);

-- Index tambahan jika data sudah > 1000 baris agar query sort & antrean sync tetap cepat
CREATE INDEX idx_notes_updated_at ON notes(updated_at DESC);
CREATE INDEX idx_notes_dirty ON notes(dirty);

CREATE TABLE cached_posts(
  id INTEGER PRIMARY KEY,
  payload TEXT NOT NULL,
  cached_at TEXT NOT NULL
);
```

## 5. Hasil Verifikasi Checklist AI

1. **Apakah daftar catatan ditaruh di SharedPreferences?** Tidak. Hanya `dark_mode` dan `last_opened_at` yang masuk `SharedPreferences`, sedangkan catatan masuk ke SQLite (`sqflite`).
2. **Apakah skema mendukung antrean sync?** Ya, tabel `notes` punya kolom `dirty` (`0`/`1`) dan `updated_at` (ISO-8601) untuk menandai catatan yang belum terkirim dan menyelesaikan konflik.
3. **Apakah klaim "real-time" didukung stream?** Hanya `Drift` dan `Hive` yang punya `watch()` bawaan. `sqflite` tidak punya stream bawaan, jadi di aplikasi ini reaktivitas ditangani dengan memanggil `ref.invalidateSelf()` di `NotesNotifier` setiap selesai CRUD atau sync.
4. **Apakah estimasi boilerplate masuk akal?** Setelah dicek dengan `flutter pub add`, `sqflite` + `shared_preferences` tidak perlu `build_runner` sama sekali sehingga lebih cepat disiapkan dibanding `Drift`.
5. **Keputusan final:** Tetap memakai `SharedPreferences` untuk pengaturan dan `sqflite` untuk catatan + cache posts, bukan `Drift`, karena kebutuhan aplikasi ini masih sederhana dan tidak butuh query reaktif multi-tabel yang kompleks.
