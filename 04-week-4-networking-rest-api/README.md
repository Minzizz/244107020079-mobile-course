# 🌐 Week 4: Networking & REST API

## Identitas Mahasiswa

| Aspek | Keterangan |
|---|---|
| **Nama** | Amin Aziz Sudjud |
| **NIM** | 244107020079 |
| **Kelas** | TI-3D |
| **Mata Kuliah** | Pemrograman Mobile (Semester 5) |
| **Topik Modul** | #04 — Networking & REST API (Dio, Repository Pattern, Riverpod, Infinite Scroll) |

---

## 1. Ringkasan & Konteks Pembelajaran (Korelasi Week 1, 2, 3, dan 4)

Perjalanan pembelajaran Pemrograman Mobile hingga Week 4 membentuk pondasi arsitektur aplikasi mobile yang kokoh dan scalable:

- **Week 1 (Flutter Refresh & Ecosystem)**: Memahami paradigma dasar *declarative UI* (`UI = f(state)`), struktur *widget tree*, serta eksekusi multi-platform (Chrome Web dan Desktop).
- **Week 2 (Declarative UI & Responsive Design)**: Membangun UI adaptif menggunakan `LayoutBuilder`, `GridView`, dynamic theming berbasis Material 3 (`ColorScheme.fromSeed`), modularisasi widget reusable, serta aksesibilitas `Semantics`.
- **Week 3 (Navigation & State Management)**: Memisahkan state dari widget tree menggunakan **Riverpod 2/3** (`Notifier`, `AsyncNotifier`, dan `AsyncValue`) serta menerapkan navigasi deklaratif terpusat berbasis URL path parameter dengan **GoRouter**.
- **Week 4 (Networking & REST API)**: Mengintegrasikan aplikasi dengan dunia luar melalui komunikasi HTTP/REST API menggunakan **Dio** dan **Repository Pattern**. Data JSON dari server dipetakan secara *null-safe* ke model Dart, siklus data asinkron dikelola secara reaktif dengan `AsyncNotifierProvider`, penanganan error jaringan dipusatkan menjadi pesan ramah pengguna, serta diimplementasikan *infinite scroll pagination* yang efisien.

---

## 2. Konsep Inti Arsitektur & Networking

### A. HTTP, REST API, dan JSON
REST (*Representational State Transfer*) memetakan operasi data ke resource melalui URL dan HTTP methods:
- `GET /posts`: Membaca koleksi data tanpa efek samping (*idempotent*).
- `GET /posts/{id}`: Membaca detail satu data spesifik.
- `GET /comments?postId={id}`: Membaca koleksi komentar yang berelasi dengan post tertentu.

Setiap request HTTP menghasilkan status code yang wajib diantisipasi oleh UI aplikasi:
1. **2xx (Success)**: Menampilkan data ke antarmuka pengguna (`AsyncData`).
2. **4xx (Client Error)**: Menangani kondisi resource tidak ditemukan (`404`) atau otentikasi ditolak (`401/403`).
3. **5xx & Network Error**: Menangani server down (`500`), koneksi putus (*connection error*), atau waktu tunggu habis (*timeout*).

### B. Repository Pattern
Aturan emas arsitektur modern pada codelab ini:
> **UI dilarang keras memanggil Dio/HTTP secara langsung.**

```
┌─────────────────────────────────┐
│     UI (ConsumerWidget)         │
└────────────────┬────────────────┘
                 │ ref.watch / ref.read
                 ▼
┌─────────────────────────────────┐
│  Riverpod Provider (AsyncValue) │
└────────────────┬────────────────┘
                 │ memanggil fungsi bisnis
                 ▼
┌─────────────────────────────────┐
│       Repository Layer          │ ◄── Satu-satunya gerbang data
└────────────────┬────────────────┘
                 │ fetch HTTP
                 ▼
┌─────────────────────────────────┐
│      Dio HTTP Client (API)      │ ◄── Terpusat (BaseUrl, Timeout, Interceptor)
└────────────────┬────────────────┘
                 │ Request / Response
                 ▼
┌─────────────────────────────────┐
│    REST API (JSONPlaceholder)   │
└─────────────────────────────────┘
```

**Keuntungan Pola Ini**:
- **Separation of Concerns**: Widget UI hanya berfokus pada rendering tampilan berdasarkan state (`loading`, `error`, `empty`, `success`).
- **Testability**: Logika bisnis dan UI dapat diuji menggunakan *Fake/Mock Repository* tanpa ketergantungan koneksi internet nyata.
- **Maintainability**: Jika endpoint atau package HTTP di masa depan berganti (misal migrasi dari Dio ke http client lain), kode UI tidak terpengaruh sama sekali.

---

## 3. Praktikum 1 — Dio Terpusat & Model Data (`Post`)

### Struktur Proyek (`week4_api/`):
```
lib/
├── data/
│   ├── api_client.dart            # Inisialisasi Dio terpusat (baseUrl, timeout, LogInterceptor)
│   ├── network_errors.dart        # Pemetaan DioException ke pesan ramah pengguna
│   ├── providers.dart             # Provider utama Dio, PostRepository, dan Notifier
│   ├── paged_posts.dart           # State dan Notifier pagination infinite scroll
│   ├── comment_providers.dart     # Provider Comment (AI Challenge)
│   ├── models/
│   │   ├── post.dart              # Model Post null-safe
│   │   └── comment.dart           # Model Comment null-safe (AI Challenge)
│   └── repositories/
│       ├── post_repository.dart   # Repository CRUD Post & Pagination
│       └── comment_repository.dart# Repository Comment (AI Challenge)
├── pages/
│   ├── post_list_page.dart        # Halaman utama daftar post (4 state: loading/error/empty/success)
│   ├── paged_post_page.dart       # Halaman pagination infinite scroll
│   └── post_detail_page.dart      # Halaman detail post & daftar komentar
├── widgets/
│   └── post_tile.dart             # Reusable widget item daftar post
└── main.dart                      # Entry point, ProviderScope, dan konfigurasi GoRouter
```

### 1. Model Data Null-Safe (`lib/data/models/post.dart`)
Menggunakan tipe casting aman `(json['field'] as num?)?.toInt() ?? 0` dan `as String? ?? ''` agar tidak memicu `TypeError` jika backend mengirim data `null` atau format angka berbeda.

```dart
class Post {
  const Post({
    required this.userId,
    required this.id,
    required this.title,
    required this.body,
  });

  final int userId;
  final int id;
  final String title;
  final String body;

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'id': id,
    'title': title,
    'body': body,
  };
}
```

### 2. Klien Dio Terpusat (`lib/data/api_client.dart`)
Konfigurasi `baseUrl`, timeout koneksi 10 detik, dan interceptor logging hidup di satu fungsi `createDio()`.

```dart
Dio createDio() {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://jsonplaceholder.typicode.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    LogInterceptor(requestBody: true, responseBody: false),
  );
  return dio;
}
```

### 3. Repository Post (`lib/data/repositories/post_repository.dart`)
Menyediakan method data tanpa menyembunyikan exception (membiarkan exception naik ke provider).

---

## 4. Praktikum 2 — Riverpod Provider & Penanganan Error Ramah Pengguna

### 1. Pemetaan Pesan Error Jaringan Terpusat (`lib/data/network_errors.dart`)
Exception teknis seperti `DioExceptionType.connectionTimeout` atau `DioExceptionType.connectionError` diubah menjadi kalimat yang dimengerti pengguna awam:

```dart
String friendlyErrorMessage(Object error) {
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi lambat atau timeout. Periksa internet Anda lalu coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server. Periksa internet Anda.';
      case DioExceptionType.badResponse:
        final code = error.response?.statusCode;
        if (code == 404) return 'Data tidak ditemukan (404).';
        if (code == 401 || code == 403) {
          return 'Akses ditolak ($code). Periksa kredensial Anda.';
        }
        return 'Server bermasalah ($code). Coba lagi nanti.';
      default:
        return 'Terjadi kesalahan jaringan. Coba lagi.';
    }
  }
  return 'Terjadi kesalahan tak terduga: $error';
}
```

### 2. Provider `PostListNotifier` (`lib/data/providers.dart`)
Menggunakan `AsyncNotifier<List<Post>>` di mana method `build()` otomatis memetakan throw exception menjadi `AsyncError`, serta method `refresh()` untuk pembaruan data manual.

### 3. UI 4 State (`lib/pages/post_list_page.dart`)
Menangani kondisi:
- **Loading**: `CircularProgressIndicator` di tengah layar.
- **Error**: Pesan error ramah pengguna + tombol `FilledButton` "Coba lagi" yang mengeksekusi `ref.invalidate(postListProvider)`.
- **Empty**: Teks "Belum ada data dari server." jika daftar data kosong.
- **Success**: `RefreshIndicator` membungkus `ListView.separated` yang menampilkan item post.

---

## 5. Praktikum 3 — Pagination Dasar (Infinite Scroll)

### 1. Repository Paginated
Menambahkan query parameter `?_page={page}&_limit={limit}` pada endpoint `/posts`.

### 2. State & Notifier Pagination (`lib/data/paged_posts.dart`)
Menyimpan state halaman:
- `items`: Koleksi akumulasi item yang sudah dimuat.
- `page`: Nomor halaman saat ini.
- `isLoadingMore`: Flag indikator pemuatan halaman baru.
- `hasMore`: Status ketersediaan data berikutnya (berhenti jika item yang diterima < limit 10).
- **Double Request Guard**: Mencegah request ganda jika proses pemuatan masih berjalan atau data sudah habis:
  ```dart
  if (state.isLoadingMore || !state.hasMore) return;
  ```

### 3. Infinite Scroll dengan `ScrollController` (`lib/pages/paged_post_page.dart`)
Listener mendeteksi ketika pengguna menggulir hingga 200px sebelum batas akhir scroll (`maxScrollExtent - 200`):
```dart
_controller.addListener(() {
  if (_controller.position.pixels >=
      _controller.position.maxScrollExtent - 200) {
    ref.read(pagedPostsProvider.notifier).loadNextPage();
  }
});
```

---

## 6. AI Prompt Challenge & Verifikasi Mandiri

### Ringkasan Kegiatan AI Challenge:
1. Memberikan instruksi prompt pembuatan repository layer endpoint `/comments?postId={id}`.
2. Menganalisis kode hasil AI berdasarkan *Verification Checklist*:
   - Memastikan tidak ada pemanggilan Dio langsung dari UI.
   - Memverifikasi keamanan *null-safety* pada constructor `Comment.fromJson`.
   - Mengintegrasikan pemetaan pesan error terpusat (`friendlyErrorMessage`).
3. Mengembangkan unit test edge-case tambahan pada `test/comment_test.dart`.
4. Mengintegrasikan daftar komentar tersebut secara langsung ke halaman `PostDetailPage` (`/post/:id`).

> Laporan lengkap proses, perbandingan kode, dan alasan teknis didokumentasikan di berkas:  
> 📄 [docs/ai_challenge.md](docs/ai_challenge.md)

---

## 7. Refactoring Challenge & Testing

### 1. Tiga Refactoring yang Diimplementasikan:
1. **Ekstraksi Reusable Widget (`lib/widgets/post_tile.dart`)**:
   Memisahkan baris item post menjadi widget tersendiri dengan `CircleAvatar` nomor ID, judul tebal, subtitle ringkasan body, dan event tap navigasi.
2. **Sentralisasi Penanganan Error (`lib/data/network_errors.dart`)**:
   Memindahkan fungsi `friendlyErrorMessage` keluar dari `providers.dart` agar dapat digunakan secara universal oleh halaman paged, non-paged, dan detail.
3. **Halaman Detail Post dengan GoRouter (`/post/:id`)**:
   Membuat `lib/pages/post_detail_page.dart` yang menerima `postId` dari URL path parameter dan objek `Post` opsional dari state navigasi. Dilengkapi dengan section komentar yang dimuat secara reaktif.

### 2. Pengujian Otomatis (Unit & Widget Testing)

Berkas pengujian:
- `test/post_test.dart`:
  - `fromJson aman terhadap field yang hilang`
  - `friendlyErrorMessage untuk connection error`
  - `provider sukses dengan repository palsu (FakePostRepository)`
  - `provider error dengan repository palsu (FakePostRepository)`
- `test/comment_test.dart`:
  - `Comment Model Tests fromJson aman terhadap field yang hilang (missing fields)`
  - `Comment Model Tests fromJson aman terhadap nilai null dan tipe numerik floating`
  - `Comment Model Tests toJson menghasilkan Map yang sesuai`
- `test/widget_test.dart`:
  - Smoke test `MyApp renders PostListPage with AppBar title and mock items`

#### Hasil Eksekusi Test:
```
00:18 +8: All tests passed!
```
Semua 8 pengujian berhasil lulus 100%.

#### Hasil Analisis Kode:
```
flutter analyze
Analyzing week4_api...
No issues found! (ran in 10.7s)
```
Kode bersih tanpa warning maupun error linter.

---

## 8. Panduan & Tampilan Screenshot

Berikut daftar tangkapan layar yang harus diambil dan ditempatkan pada folder `screenshots/`:

### 1. Layar Utama Data Berhasil Dimuat (`01_posts_list_success.png`)
*Menampilkan daftar 100 posts dari JSONPlaceholder API saat koneksi internet aktif.*
![01 Posts List Success](screenshots/01_posts_list_success.png)

---

### 2. State Loading Aplikasi (`02_posts_loading.png`)
*Menampilkan CircularProgressIndicator di tengah layar saat data sedang diambil.*
![02 Posts Loading](screenshots/02_posts_loading.png)

---

### 3. State Error & Tombol Coba Lagi saat Offline (`03_posts_error_offline.png`)
*Menampilkan pesan ramah 'Tidak dapat terhubung ke server. Periksa internet Anda.' dan tombol 'Coba lagi' saat koneksi dimatikan.*
![03 Posts Error Offline](screenshots/03_posts_error_offline.png)

---

### 4. Pagination Infinite Scroll (`04_paged_posts_infinite_scroll.png`)
*Menampilkan halaman pagination dengan indikator loading di bagian bawah list saat memuat halaman berikutnya.*
![04 Paged Posts Infinite Scroll](screenshots/04_paged_posts_infinite_scroll.png)

---

### 5. Akhir Data Pagination (`05_paged_posts_end_of_data.png`)
*Menampilkan pesan 'Semua data termuat.' setelah mencapai halaman terakhir (100 item).*
![05 Paged Posts End of Data](screenshots/05_paged_posts_end_of_data.png)

---

### 6. Detail Post & Komentar (Integrasi AI Challenge) (`06_post_detail_and_comments.png`)
*Halaman detail `/post/:id` menampilkan judul lengkap, isi post, serta daftar komentar dari `/comments?postId={id}`.*
![06 Post Detail and Comments](screenshots/06_post_detail_and_comments.png)

---

### 7. Verifikasi Terminal: `flutter analyze` (`07_flutter_analyze_success.png`)
*Bukti terminal menunjukkan 'No issues found!'.*
![07 Flutter Analyze Success](screenshots/07_flutter_analyze_success.png)

---

### 8. Verifikasi Terminal: `flutter test` (`08_flutter_test_success.png`)
*Bukti terminal menunjukkan 'All tests passed!' (8 test lulus).*
![08 Flutter Test Success](screenshots/08_flutter_test_success.png)

---

## 9. Refleksi Pembelajaran

### 1. Mengapa UI dilarang memanggil Dio langsung? Apa yang rusak jika aturan ini dilanggar?
Jika UI memanggil Dio langsung:
- **Tight Coupling**: Widget UI menjadi terikat erat dengan implementasi teknis HTTP. Jika endpoint URL, struktur header, format auth, atau library HTTP berganti, seluruh file widget UI harus diubah.
- **Kesulitan Pengujian (Untestable)**: Widget UI tidak dapat diuji secara terisolasi tanpa memicu request HTTP sungguhan atau konfigurasi mocking HTTP yang rumit.
- **Duplikasi Penanganan Error**: Logika parsing error status code (404, 500, timeout) akan terduplikasi di setiap widget yang membutuhkan data.
- **Pelanggaran Single Responsibility Principle**: Tugas widget adalah menyusun antarmuka dan merespons interaksi pengguna, bukan mengurusi jaringan.

### 2. Kapan pagination client-side cukup, dan kapan harus mengandalkan pagination server (`_page`/`_limit`)?
- **Pagination Client-Side Cukup**: Ketika total seluruh data berukuran kecil hingga moderat (misalnya kurang dari 50–100 record atau ukuran payload < 100 KB) dan data jarang berubah. Seluruh data diunduh sekali di awal, lalu filter dan pagination dilakukan lokal di memori perangkat.
- **Wajib Pagination Server-Side (`_page`/`_limit`)**: Ketika data berjumlah ratusan, ribuan, atau terus bertambah (misalnya linimasa media sosial, katalog e-commerce, atau riwayat transaksi). Mengunduh seluruh data sekaligus akan memboroskan kuota internet pengguna, memicu memori perangkat *out-of-memory*, dan memperlambat waktu respon awal (*high initial latency*).

### 3. Bagaimana exception repository berubah menjadi `AsyncError` tanpa try/catch di setiap widget? Kapan try/catch eksplisit tetap dibutuhkan?
- Di Riverpod, method `build()` pada `AsyncNotifier` (atau function pada `FutureProvider`) secara otomatis membungkus eksekusi asinkron. Jika di dalam method tersebut terjadi exception yang tidak ditangkap (dibiarkan *throw* dari repository), Riverpod secara deklaratif menangkap exception tersebut dan menyimpannya ke dalam state `AsyncError(error, stackTrace)`. Widget kemudian cukup mengonsumsinya menggunakan `asyncValue.when(loading: ..., error: ..., data: ...)`.
- **Kapan try/catch eksplisit tetap dibutuhkan?**:
  1. Pada method aksi mutasi sekunder yang dipicu oleh interaksi pengguna (misal tombol refresh manual, form submit, atau tombol delete) di mana kita ingin mengatur `state = AsyncLoading()` lalu menangkap kegagalan secara spesifik untuk memperbarui state notifier atau menampilkan `SnackBar`.
  2. Saat ingin melakukan transformasi exception teknis tingkat rendah menjadi custom domain exception sebelum dilempar ke layer atas.

### 4. Bagian mana dari hasil AI yang Anda perbaiki, dan mengapa?
1. **Menghilangkan Duplikasi Pemetaan Error**: Hasil AI awal membuat method penerjemah error lokal tersendiri di dalam repository comment. Saya memperbaikinya dengan mengintegrasikan fungsi terpusat `friendlyErrorMessage` dari `lib/data/network_errors.dart` agar konsisten dan DRY.
2. **Menambahkan Provider Family (`postCommentsProvider.family`)**: Notifier comment awal dari AI bersifat *singleton state* yang nilainya ditimpa setiap kali post lain dibuka. Saya menambahkan provider family agar komentar tersimpan independen per `postId` saat pengguna bernavigasi bolak-balik antar detail post.
3. **Menambahkan Pengujian Edge-Case**: Hasil AI hanya menguji data valid dengan field hilang. Saya menambahkan test parsing angka floating (`5.0` ke integer) dan serialisasi `toJson` untuk mencegah crash runtime yang tidak terduga.

---

## 10. Cara Menjalankan Project

1. **Masuk ke Direktori Proyek**:
   ```bash
   cd week4_api
   ```

2. **Unduh Dependensi**:
   ```bash
   flutter pub get
   ```

3. **Jalankan Analisis Statis Kode**:
   ```bash
   flutter analyze
   ```
   *(Harus menghasilkan: `No issues found!`)*

4. **Jalankan Seluruh Test**:
   ```bash
   flutter test
   ```
   *(Harus menghasilkan: `All tests passed!`)*

5. **Jalankan Aplikasi**:
   - Menjalankan pada browser Chrome:
     ```bash
     flutter run -d chrome
     ```
   - Menjalankan pada Windows Desktop:
     ```bash
     flutter run -d windows
     ```
   - Menjalankan pada Emulator / Perangkat Android:
     ```bash
     flutter run
     ```
