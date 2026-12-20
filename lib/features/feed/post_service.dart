import 'package:cloud_firestore/cloud_firestore.dart';

const kPostLimit = 500;

enum PostKind { post, job }

class Post {
  final String id;
  final String authorId;
  final PostKind kind;
  final String text;
  final List<String> likedBy;
  final DateTime createdAt;

  const Post({
    required this.id,
    required this.authorId,
    required this.kind,
    required this.text,
    required this.likedBy,
    required this.createdAt,
  });

  factory Post.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Post(
      id: doc.id,
      authorId: data['authorId'] as String? ?? '',
      kind: data['kind'] == 'job' ? PostKind.job : PostKind.post,
      text: data['text'] as String? ?? '',
      likedBy: List<String>.from(data['likedBy'] ?? const []),
      // A just-written post has no server time until the server answers.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// Posts and job posts of the community.
class PostService {
  final FirebaseFirestore _db;

  PostService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  /// Newest first.
  Stream<List<Post>> latest({int limit = 30}) => _posts
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => [for (final d in s.docs) Post.fromDoc(d)]);

  Future<void> create({
    required String authorId,
    required PostKind kind,
    required String text,
  }) async {
    final body = text.trim();
    if (body.isEmpty) throw ArgumentError('A post needs some text');
    if (body.length > kPostLimit) throw ArgumentError('A post is too long');
    await _posts.add({
      'authorId': authorId,
      'kind': kind.name,
      'text': body,
      'likedBy': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> toggleLike(String postId, String me, {required bool liked}) =>
      _posts.doc(postId).update({
        'likedBy': liked
            ? FieldValue.arrayRemove([me])
            : FieldValue.arrayUnion([me]),
      });

  Future<void> delete(String postId) => _posts.doc(postId).delete();
}

/// Keeps one kind when [kind] is given.
List<Post> only(List<Post> posts, PostKind? kind) => kind == null
    ? posts
    : [
        for (final p in posts)
          if (p.kind == kind) p,
      ];
