# Screenshots Week 6

Simpan screenshot bukti pengujian di folder ini setelah menghubungkan `google-services.json` dan menjalankan di perangkat/emulator Android:

1. `01_login_and_guard.png` — Halaman login saat belum terautentikasi (redirect oleh GoRouter).
2. `02_home_masked_token.png` — Halaman utama menampilkan preview token terpotong (`mock-access-...` / FCM token terpotong), bukan token penuh.
3. `fcm-console-test.png` — Hasil uji kirim notifikasi pertama dari Firebase Console saat aplikasi di background.
4. `04_foreground_banner.png` — Banner notifikasi lokal muncul saat aplikasi terbuka (foreground).
5. `05_deep_link_announcement.png` — Halaman `/pengumuman/3` terbuka setelah notifikasi diklik (foreground / background / terminated).
6. `06_analyze_and_test.png` — Terminal `flutter analyze` dan `flutter test` lulus semua.
