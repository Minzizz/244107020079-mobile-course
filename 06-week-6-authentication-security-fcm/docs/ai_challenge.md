# AI Challenge — PushService FCM & Auth

Catatan pengerjaan AI Challenge untuk Modul 06 (Authentication, Security & FCM).

## 1. Prompt yang Dipakai

```text
Aplikasi Flutter Campus Notification App.
Stack: firebase_messaging, flutter_local_notifications,
flutter_secure_storage, go_router, Riverpod.
Buatkan PushService dengan:
- requestPermission + getToken + onTokenRefresh (kirim ke POST /devices)
- onMessage (tampilkan local notification manual)
- onMessageOpenedApp + getInitialMessage (navigasi ke data.route)
- subscribe/unsubscribe topic pengumuman-kampus
- background handler top-level dengan @pragma('vm:entry-point')
Tandai bagian yang BERBEDA untuk Android 13+ vs iOS,
dan bagian yang tidak boleh mengakses BuildContext.
```

## 2. Draf Awal AI vs Perbaikan Manual

| Bagian | Output Awal AI | Perbaikan yang Dilakukan |
|---|---|---|
| **Background handler** | Top-level function dengan `@pragma('vm:entry-point')` dan tidak mengakses `BuildContext`. | Sudah sesuai, dipertahankan di `lib/messaging/push_service.dart` dengan komentar pengingat agar tidak mengakses Riverpod/UI di isolate background. |
| **`onTokenRefresh`** | Hanya mencetak token ke `debugPrint(token)`. | Diperbaiki: token baru tidak dicetak penuh ke console (pakai `maskToken()` untuk preview) dan diteruskan ke callback `onToken` untuk dikirim ke backend (`POST /devices`). |
| **String rute deep link** | Hardcode `'/pengumuman/3'` dan `'/login'` langsung di UI dan `PushService`. | Dipindahkan ke konstanta terpusat di `lib/routes.dart` (`AppRoutes`). |
| **Parsing `RemoteMessage`** | Langsung membaca `message.data['route']` di dalam listener `onMessage`. | Diekstrak menjadi fungsi murni `routeFromMessage(Map<String, dynamic> data)` supaya bisa di-unit-test tanpa Firebase. |
| **Interceptor 401 Dio** | Mencoba refresh tanpa flag pengaman sehingga berisiko loop jika retry tetap 401. | Ditambahkan penanda `extra['_retried'] = true` agar refresh hanya dicoba **1 kali**, lalu `TokenStore.clear()` jika gagal. |
| **Startup tanpa `google-services.json`** | `Firebase.initializeApp()` langsung memicu error jika file konfigurasi belum ada. | Dibungkus `try/catch` di `main.dart` agar fitur auth, secure storage, dan simulasi deep link tetap bisa diuji sambil menunggu setup Firebase Console. |

## 3. Perbedaan Android 13+ vs iOS

- **Android 13+ (API 33+):** Wajib `requestPermission()` untuk izin `POST_NOTIFICATIONS` saat runtime. Saat foreground, `flutter_local_notifications` membutuhkan `AndroidNotificationChannel` (`AndroidNotificationDetails`).
- **iOS:** Selain `requestPermission()`, perlu APNs Key/Certificate di Firebase Console dan capability *Push Notifications* + *Background Modes (Remote notifications)* di Xcode.

## 4. Checklist Verifikasi

- [x] Background handler berupa fungsi top-level dengan `@pragma('vm:entry-point')` dan tidak menyentuh `BuildContext`.
- [x] `onTokenRefresh` terhubung ke callback pengiriman token ke backend (`POST /devices`), bukan hanya `print`.
- [x] Foreground menampilkan banner manual lewat `flutter_local_notifications` (`showForegroundBanner`).
- [x] Token tidak di-hardcode dan tidak dicetak utuh (`maskToken`).
- [ ] Uji langsung di perangkat Android dengan `google-services.json` + Firebase Console untuk melengkapi screenshot 3 state (foreground/background/terminated).
