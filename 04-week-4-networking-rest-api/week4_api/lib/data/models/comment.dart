/// Model data untuk Comment yang merepresentasikan resource /comments dari JSONPlaceholder.
/// Didesain aman null (null-safe) dengan fallback default untuk mencegah crash runtime.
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

  /// Factory constructor fromJson dengan konversi aman null:
  /// - Field numerik dicasting ke num? terlebih dahulu sebelum toInt()
  /// - Field String diberi fallback string kosong jika null atau tidak ada
  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      postId: (json['postId'] as num?)?.toInt() ?? 0,
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  /// Konversi objek Comment kembali ke format Map (JSON)
  Map<String, dynamic> toJson() => {
        'postId': postId,
        'id': id,
        'name': name,
        'email': email,
        'body': body,
      };
}
