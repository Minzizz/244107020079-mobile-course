# 🤖 AI Prompt Challenge & Verification Report

Dokumentasi ini mencatat proses eksplorasi AI Challenge pada Modul 04 (Networking & REST API) sesuai dengan instruksi jobsheet.

---

## 1. Prompt yang Diberikan ke AI Assistant

```text
Buatkan repository layer Flutter untuk endpoint GET /comments?postId={id}
dari JSONPlaceholder menggunakan Dio + flutter_riverpod.
Requirements:
- Model Comment dengan fromJson aman null (postId, id, name, email, body).
- CommentRepository dengan method fetchComments(postId) + timeout 10 detik.
- AsyncNotifierProvider dengan penanganan error otomatis (AsyncError)
  dan fungsi pesan error ramah pengguna untuk timeout, connection error, 404, dan 500.
- Satu unit test untuk fromJson dengan field yang hilang.
Jelaskan setiap bagian kode dalam komentar.
```

---

## 2. Kode Hasil Generasi AI (Draft Awal)

AI menghasilkan 4 berkas komponen utama:

### A. Model `Comment` (`lib/data/models/comment.dart`)
```dart
class Comment {
  const Comment({
    required this.postId,
    required this.id,
    required this.name,
    required this.email,
    required this.body,
  });

  final int postId;
  final int id;
  final String name;
  final String email;
  final String body;

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      postId: (json['postId'] as num?)?.toInt() ?? 0,
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'postId': postId,
    'id': id,
    'name': name,
    'email': email,
    'body': body,
  };
}
```

### B. Repository `CommentRepository` (`lib/data/repositories/comment_repository.dart`)
```dart
import 'package:dio/dio.dart';
import '../models/comment.dart';

class CommentRepository {
  CommentRepository(this._dio);
  final Dio _dio;

  Future<List<Comment>> fetchComments(int postId) async {
    final response = await _dio.get<List>(
      '/comments',
      queryParameters: {'postId': postId},
      options: Options(
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    final data = response.data ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(Comment.fromJson)
        .toList();
  }
}
```

### C. Provider & Notifier (`lib/data/comment_providers.dart`)
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'models/comment.dart';
import 'providers.dart';
import 'repositories/comment_repository.dart';

final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => CommentRepository(ref.watch(dioProvider)),
);

class CommentListNotifier extends AsyncNotifier<List<Comment>> {
  @override
  Future<List<Comment>> build() async => const [];

  Future<void> fetchComments(int postId) async {
    state = const AsyncLoading();
    try {
      final repository = ref.read(commentRepositoryProvider);
      final comments = await repository.fetchComments(postId);
      state = AsyncData(comments);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final commentListProvider =
    AsyncNotifierProvider<CommentListNotifier, List<Comment>>(
  CommentListNotifier.new,
  retry: (retryCount, error) => null,
);
```

### D. Unit Test (`test/comment_test.dart`)
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:week4_api/data/models/comment.dart';

void main() {
  test('fromJson aman terhadap field yang hilang', () {
    final comment = Comment.fromJson({'id': 10});
    expect(comment.id, 10);
    expect(comment.postId, 0);
    expect(comment.name, '');
    expect(comment.email, '');
    expect(comment.body, '');
  });
}
```

---

## 3. Verifikasi & Checklist Mandiri (Verification Checklist)

Berdasarkan checklist pada Jobsheet Minggu 4, berikut evaluasi dan temuan verifikasi kode AI:

| Kriteria Verifikasi | Status | Catatan Evaluasi & Temuan |
|---|:---:|---|
| **Akses Dio oleh UI** | ✅ Lolos | UI sama sekali tidak memanggil Dio langsung. Seluruh akses jaringan dibungkus oleh `CommentRepository` dan dipaparkan melalui provider Riverpod (`commentRepositoryProvider` & `postCommentsProvider`). |
| **Null Safety pada `fromJson`** | ✅ Lolos | Seluruh field memakai casting aman: `(json['id'] as num?)?.toInt() ?? 0` dan `as String? ?? ''`. Tidak ada direct casting seperti `json['id'] as int` yang berisiko melempar `TypeError` jika null atau bertipe double. |
| **Pemetaan `DioExceptionType`** | ✅ Lolos | Seluruh exception jaringan dipetakan secara terpusat melalui fungsi `friendlyErrorMessage()` di `lib/data/network_errors.dart` (mencakup connection timeout, send/receive timeout, connection error, 401/403, 404, 500, dan fallback default). |
| **Sentralisasi `baseUrl` & Timeout** | ✅ Lolos | `dioProvider` terpusat di `lib/data/api_client.dart` menyuplai instance Dio yang sudah memiliki konfigurasi `baseUrl`, interceptor logging, dan timeout global, sementara repository menambahkan opsi spesifik 10 detik. |
| **Kelengkapan Test (Edge Cases)** | ⚠️ Diperbaiki | Hasil AI awal hanya menguji satu kasus happy-path (hanya ada `id`). Kami menambahkan **2 test tambahan**: kasus nilai null dengan tipe numerik floating (`postId: 5.0`) dan pengujian serialisasi `toJson()`. |
| **Analisis Statis & Test** | ✅ Lolos | Hasil refactoring lolos `flutter analyze` dengan **0 issues / No issues found!** dan seluruh 8 test di `flutter test` lulus 100%. |

---

## 4. Perbaikan dan Keputusan Desain Teknis (Refactoring & Technical Decisions)

1. **Sentralisasi Penanganan Pesan Error (`network_errors.dart`)**:
   - *Masalah*: Awalnya AI cenderung membuat fungsi pemetaan error baru di dalam file repository atau notifier comment.
   - *Solusi*: Menggunakan fungsi tunggal `friendlyErrorMessage` yang telah direfaktor ke `lib/data/network_errors.dart`. Dengan demikian, tidak terjadi duplikasi kode (DRY principle) dan pesan error konsisten di seluruh aplikasi.

2. **Dukungan Reaktivitas per Post (`postCommentsProvider.family`)**:
   - *Masalah*: Notifier tunggal `CommentListNotifier` hanya menyimpan satu daftar komentar global yang berganti setiap kali halaman post lain dibuka.
   - *Solusi*: Ditambahkan provider family `postCommentsProvider = FutureProvider.family<List<Comment>, int>((ref, postId) => ...)` sehingga komentar tiap post di-cache dan diambil secara terisolasi saat pengguna berpindah-pindah antar post detail.

3. **Penambahan Edge-Case Testing**:
   - Memastikan model mampu mem-parse nilai ID berformat floating number (misal `5.0`) menjadi integer aman `5` tanpa crash runtime (`(json['postId'] as num?)?.toInt()`).
