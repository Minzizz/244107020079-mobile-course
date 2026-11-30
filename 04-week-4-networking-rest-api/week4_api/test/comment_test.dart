import 'package:flutter_test/flutter_test.dart';
import 'package:week4_api/data/models/comment.dart';

void main() {
  group('Comment Model Tests', () {
    test('fromJson aman terhadap field yang hilang (missing fields)', () {
      final json = {'id': 10};
      final comment = Comment.fromJson(json);

      expect(comment.id, 10);
      expect(comment.postId, 0);
      expect(comment.name, '');
      expect(comment.email, '');
      expect(comment.body, '');
    });

    test('fromJson aman terhadap nilai null dan tipe numerik floating', () {
      final json = {
        'postId': 5.0,
        'id': 12,
        'name': null,
        'email': null,
        'body': null,
      };
      final comment = Comment.fromJson(json);

      expect(comment.postId, 5);
      expect(comment.id, 12);
      expect(comment.name, '');
      expect(comment.email, '');
      expect(comment.body, '');
    });

    test('toJson menghasilkan Map yang sesuai', () {
      const comment = Comment(
        postId: 1,
        id: 2,
        name: 'John Doe',
        email: 'john@example.com',
        body: 'Komentar pengujian',
      );

      final json = comment.toJson();

      expect(json['postId'], 1);
      expect(json['id'], 2);
      expect(json['name'], 'John Doe');
      expect(json['email'], 'john@example.com');
      expect(json['body'], 'Komentar pengujian');
    });
  });
}
