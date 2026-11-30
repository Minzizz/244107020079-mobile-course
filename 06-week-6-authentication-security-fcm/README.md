# Week 6: Authentication, Security & FCM

- **Nama:** Amin Aziz Sudjud
- **NIM:** 244107020079
- **Kelas:** TI-3D
- **Mata Kuliah:** Pemrograman Mobile (Semester 5)

## Tujuan

Membangun aplikasi **Campus Notification App (`campus_notify`)** dengan autentikasi berbasis token yang disimpan aman di `flutter_secure_storage`, refresh token otomatis di Dio saat `401`, route guard GoRouter, serta integrasi dasar Firebase Cloud Messaging (FCM) dan local notification untuk 3 app state.

## Fitur Utama

1. **Autentikasi, Secure Storage & Auto Refresh**
   - `TokenStore` (`lib/data/token_store.dart`) menyimpan `access_token` dan `refresh_token` lewat `flutter_secure_storage` (tidak di `SharedPreferences`).
   - `AuthRepository` (`lib/data/auth_repository.dart`) menyediakan mock login & refresh yang siap diganti Firebase Auth / backend kampus.
   - `buildApiClient` (`lib/data/api_client.dart`) menambahkan header `Authorization: Bearer ...` dan mencoba refresh **1 kali** jika server menjawab `401`; jika refresh gagal, token dibersihkan dan pengguna diarahkan ke `/login`.
   - GoRouter (`lib/main.dart`) menjaga semua rute: belum login otomatis diarahkan ke `/login`.
2. **Keamanan Dasar**
   - Tidak ada secret/API key yang di-hardcode.
   - Token selalu dipotong lewat `maskToken()` sebelum tampil di UI maupun log.
   - Error jaringan dari Dio dipetakan menjadi pesan ramah pengguna di `lib/data/api_errors.dart`.
3. **FCM, Permission, Token Lifecycle & Topic**
   - `PushService` (`lib/messaging/push_service.dart`) menangani izin notifikasi (`requestNotificationPermission`), registrasi & rotasi token (`register()` + `onRegistered`, serta catatan endpoint `POST /devices`), serta langganan topik `pengumuman-kampus`.
   - Background handler ditulis sebagai fungsi top-level dengan `@pragma('vm:entry-point')`.
   - Konstanta rute dipusatkan di `lib/routes.dart` dan parsing payload ke rute dipisahkan di fungsi murni `routeFromMessage()` agar mudah di-unit-test.

## Stack Teknologi

- Flutter & Dart
- `flutter_riverpod`
- `go_router`
- `dio`
- `flutter_secure_storage`
- `firebase_core` & `firebase_messaging`
- `flutter_local_notifications`

## Tabel Pengujian 3 App State (FCM)

> Catatan: Untuk uji end-to-end dengan pesan push sungguhan, letakkan `google-services.json` di `campus_notify/android/app/` dan jalankan di perangkat/emulator Android dengan Google Play Services.

| State | Yang Diharapkan | Cara Uji | Status |
|---|---|---|---|
| **Foreground** | Banner lokal muncul lewat `flutter_local_notifications`, klik masuk ke `/pengumuman/3` | Aplikasi terbuka, kirim notifikasi dengan `notification` + `data: {"route": "/pengumuman/3"}` dari Firebase Console | Diimplementasikan (`listenForeground` + `showForegroundBanner`), menunggu uji perangkat + `google-services.json` |
| **Background** | Banner sistem muncul, klik masuk ke `/pengumuman/3` lewat `onMessageOpenedApp` | Tekan Home, kirim dari Firebase Console, klik banner notifikasi | Diimplementasikan (`onMessageOpenedApp`), menunggu uji perangkat + `google-services.json` |
| **Terminated** | Aplikasi terbuka ke `/pengumuman/3` lewat `getInitialMessage()` | Swipe-close aplikasi, kirim dari Firebase Console, klik banner notifikasi | Diimplementasikan (`handleTerminated`), menunggu uji perangkat + `google-services.json` |

## AI Verification Checklist

Ringkasan temuan (detail di [docs/ai_challenge.md](docs/ai_challenge.md)):
- Background handler sudah top-level dengan `@pragma('vm:entry-point')` dan tidak menyentuh `BuildContext`.
- Token lifecycle diperbaiki agar `onRegistered` (pengganti `onTokenRefresh` di `firebase_messaging` v17+) memanggil callback ke backend, bukan sekadar `print` ke console.
- Foreground memakai `flutter_local_notifications` manual agar banner tetap muncul saat aplikasi terbuka.
- Rute dan parsing payload (`routeFromMessage`) diekstrak dari draf AI supaya tidak duplikat dan bisa di-unit-test tanpa Firebase.

## Refleksi

1. **Mengapa refresh token tidak boleh disimpan di SharedPreferences? Apa risikonya bila bocor?**
   `SharedPreferences` menyimpan data dalam file XML/plist plaintext tanpa enkripsi bawaan. Di perangkat yang di-root atau lewat backup/akses file lokal, pihak lain bisa membaca refresh token tersebut lalu terus menerbitkan access token baru atas nama pengguna sampai masa berlaku refresh token habis.
2. **Apa yang rusak bila `onTokenRefresh` / `onRegistered` diabaikan selama satu semester perkuliahan?**
   Saat aplikasi di-install ulang, cache/data dihapus, atau Firebase merotasi token perangkat, backend masih menyimpan token lama yang sudah tidak valid. Akibatnya mahasiswa tidak lagi menerima notifikasi pengumuman penting karena pesan FCM selalu gagal/tertolak.
3. **Kapan memakai topik dan kapan memakai token perangkat? Beri contoh pesan kampus untuk masing-masing.**
   - **Topik** dipakai untuk broadcast ke banyak pengguna sekaligus, contohnya pengumuman libur akademik atau info seminar untuk seluruh mahasiswa (`pengumuman-kampus`).
   - **Token perangkat** dipakai untuk pesan personal/sensitif ke satu akun tertentu, contohnya notifikasi nilai mata kuliah keluar atau tagihan UKT mahasiswa yang bersangkutan.
4. **Bagian mana dari draf AI yang ditolak atau diperbaiki, dan mengapa?**
   Draf AI awal mencetak token langsung ke console saat `onTokenRefresh`, menaruh string rute hardcode di berbagai tempat, dan belum memberi batas 1x retry pada interceptor `401`. Semua bagian itu diperbaiki dengan `maskToken()`, pemusatan rute di `lib/routes.dart`, fungsi murni `routeFromMessage()`, serta flag `_retried` di interceptor Dio.

## Cara Menjalankan

```bash
cd campus_notify
flutter pub get
flutter analyze
flutter test
flutter run
```

*(Jika ingin menguji FCM Console sungguhan di Android, tambahkan file `google-services.json` ke `campus_notify/android/app/` dari Firebase Console.)*

## Hasil Verifikasi

- `flutter analyze`: **No issues found!**
- `flutter test`: **8 test lulus** (`7` unit/provider/interceptor test di `test/auth_push_test.dart` dan `1` widget test GoRouter guard di `test/widget_test.dart`).
- Daftar screenshot yang perlu dilengkapi saat uji perangkat ada di [screenshots/README.md](screenshots/README.md).
