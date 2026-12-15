# Checklist Audit & Code Review Tengah Semester

Dokumen ini mencatat hasil audit repository terhadap project Minggu 5–7 (`07-week-7-clean-architecture/week7_clean_notes/`).

## 1. Audit Riwayat Git (`git log --oneline -15`, `git branch -a`, `git status`)

Hasil pemeriksaan pada root repository (`aziz-mobile-course`):
- **Branch aktif:** hanya `* main` (`remotes/origin/main`). Belum ada branch `develop`, `feature/*`, atau `fix/*`.
- **Temuan commit langsung ke `main`:** Commit Minggu 1–7 (`1416855 week 7 done`, `e13c380 week 6 done`, `a624172 week 5 done`, `1b4d865 week 4 done`) langsung di-push ke `main`.
- **Temuan pesan commit kurang deskriptif:** Beberapa commit memakai pesan terlalu umum (`6e487e0 Finished`, `4332c58 chore: repair error`, `a29aec4 added screenshot`).

### Perbaikan Pesan Commit Lama (Simulasi Konvensional)

| Commit Lama | Masalah | Penulisan Ulang (Conventional Commits) | Alasan |
|---|---|---|---|
| `6e487e0 Finished` | Tidak menjelaskan apa yang selesai dan di modul mana. | `feat(week3): selesaikan halaman todo dan filter status` | Jelas tipe (`feat`), scope (`week3`), dan cakupan perubahannya. |
| `4332c58 chore: repair error` | Tidak menyebut error apa yang diperbaiki dan file terkait. | `fix(week2): perbaiki overflow layout pada layar sempit` | Tipe `fix` sesuai perbaikan bug, lengkap dengan komponen yang diperbaiki. |
| `1416855 week 7 done` | Terlalu umum, menyulitkan pelacakan perubahan saat `git bisect` atau revert. | `refactor(notes): pisahkan layer clean architecture untuk notes, posts, settings` | Menjelaskan tipe perubahan (`refactor`), scope (`notes`), dan inti arsitekturnya. |

## 2. Rencana Branching & Template Pull Request

Untuk pekerjaan paruh kedua (Minggu 8–16):
- Buat branch `develop` dari `main` satu kali (`git checkout -b develop && git push -u origin develop`), lalu jadikan target default PR.
- Setiap fitur/perbaikan dikerjakan pada branch pendek (`feature/*` atau `fix/*`) < 300 baris perubahan per PR.

### Template PR Kecil (< 300 baris)

```markdown
Judul: feat(notes): validasi judul kosong saat edit detail + unit test

Masalah:
Pengguna masih berpotensi menyimpan perubahan judul kosong pada halaman detail tanpa pesan error yang jelas (`NoteDetailPage._save` hanya `return;` diam-diam).

Solusi:
Pindahkan validasi judul tidak kosong ke use case `UpdateNote` di `domain/usecases/` agar konsisten dengan `AddNote`, lalu tampilkan SnackBar pesan error di UI.

Cara uji:
1. Buka salah satu catatan di `/note/:id`, kosongkan judul, lalu tekan Simpan Perubahan -> pesan error muncul.
2. Jalankan `flutter analyze` dan `flutter test`.
Closes #<nomor-issue>
```

## 3. Penilaian Kesiapan Tengah Semester

| Kriteria | Status | Bukti |
|---|---|---|
| Struktur feature-first terbukti | **Lulus** | `lib/features/{notes,posts,settings}/{domain,data,presentation}` + `lib/core/` + `lib/infrastructure/`. |
| Sterilitas layer (`grep`) | **Lulus (0 pelanggaran)** | `domain/` dan `core/` memiliki 0 import `flutter`, `dio`, `sqflite`, `shared_preferences`; `pages/` dan `widgets/` 0 instansiasi manual `RepositoryImpl`/`Dio`. |
| `flutter analyze` bersih | **Lulus** | `No issues found! (ran in 23.0s)`. |
| `flutter test` hijau | **Lulus** | `7/7` test lulus (`get_notes_test.dart` & `widget_test.dart`). |
| `dart format --output=none --set-exit-if-changed .` | **Perlu perhatian** | 18 dari 31 file di `week7_clean_notes` belum terformat sesuai `dart format`; otomatisasi CI ditambahkan di `.github/workflows/ci.yml`. |
| Peer review & PR ter-merge di GitHub | **Di-skip (peer review)** | Peer review di-skip sesuai arahan mahasiswa; branch `develop` & `feature/weeks-8-15-portfolio` dibuat dan di-push. |
