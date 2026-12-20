import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/feed/post_service.dart';

void main() {
  test('posts are written, liked, filtered and deleted', () async {
    final service = PostService(FakeFirebaseFirestore());
    await service.create(authorId: 'a', kind: PostKind.post, text: ' Hello ');
    await service.create(
      authorId: 'b',
      kind: PostKind.job,
      text: 'Flutter dev',
    );
    var posts = await service.latest().first;
    expect(posts.length, 2);
    expect(posts.map((p) => p.text), containsAll(['Hello', 'Flutter dev']));
    expect(only(posts, PostKind.job).single.authorId, 'b');
    expect(only(posts, null).length, 2);

    final id = only(posts, PostKind.post).single.id;
    await service.toggleLike(id, 'b', liked: false);
    posts = await service.latest().first;
    expect(posts.firstWhere((p) => p.id == id).likedBy, ['b']);
    await service.toggleLike(id, 'b', liked: true);
    posts = await service.latest().first;
    expect(posts.firstWhere((p) => p.id == id).likedBy, isEmpty);

    await service.delete(id);
    expect((await service.latest().first).length, 1);
  });

  test('empty and oversized posts are refused', () async {
    final service = PostService(FakeFirebaseFirestore());
    expect(
      service.create(authorId: 'a', kind: PostKind.post, text: '   '),
      throwsArgumentError,
    );
    expect(
      service.create(
        authorId: 'a',
        kind: PostKind.post,
        text: 'x' * (kPostLimit + 1),
      ),
      throwsArgumentError,
    );
  });
}
