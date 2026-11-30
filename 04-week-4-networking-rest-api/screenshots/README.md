# 📸 Panduan Screenshot Praktikum Week 4

Folder ini digunakan untuk menyimpan seluruh tangkapan layar (screenshot) sebagai bukti pengerjaan Jobsheet Week 4: Networking & REST API.

| Nama File | Deskripsi Tampilan | Cara Menghasilkan / Mengambil Screenshot |
|---|---|---|
| `01_posts_list_success.png` | Layar utama `PostListPage` menampilkan daftar post yang berhasil diambil dari JSONPlaceholder (`GET /posts`). | Buka aplikasi dengan koneksi internet aktif. Tunggu hingga daftar post muncul. Tangkap layar. |
| `02_posts_loading.png` | Indikator loading (`CircularProgressIndicator`) di tengah layar saat data sedang dimuat. | Tekan tombol refresh pada AppBar atau buka aplikasi dalam kondisi throttling network. Tangkap layar saat loading berputar. |
| `03_posts_error_offline.png` | State error ramah pengguna ("Tidak dapat terhubung ke server. Periksa internet Anda.") beserta tombol "Coba lagi". | Matikan koneksi internet (atau aktifkan mode pesawat / matikan WiFi), lalu tekan tombol refresh pada AppBar. |
| `04_paged_posts_infinite_scroll.png` | Layar `PagedPostPage` saat memuat halaman berikutnya via infinite scroll (terlihat indikator loading di bagian bawah list). | Dari AppBar layar utama, klik tombol navigasi pagination (ikon panah atas-bawah), lalu scroll list ke arah bawah. |
| `05_paged_posts_end_of_data.png` | Layar `PagedPostPage` saat mencapai akhir data dengan pesan teks "Semua data termuat.". | Terus scroll ke bawah hingga halaman ke-10 (100 item selesai termuat). |
| `06_post_detail_and_comments.png` | Halaman `PostDetailPage` (`/post/:id`) menampilkan detail lengkap post dan daftar komentar dari `/comments?postId={id}`. | Ketuk salah satu item post pada list. Tunggu hingga detail dan komentar muncul. |
| `07_flutter_analyze_success.png` | Bukti terminal bahwa analisis kode statis bebas dari error dan warning (`No issues found!`). | Jalankan `flutter analyze` pada terminal di direktori `week4_api`. Tangkap layar hasilnya. |
| `08_flutter_test_success.png` | Bukti terminal bahwa seluruh unit test, model test, dan widget test berhasil (`All tests passed!`). | Jalankan `flutter test` pada terminal di direktori `week4_api`. Tangkap layar hasilnya. |
