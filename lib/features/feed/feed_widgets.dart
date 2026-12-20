import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../../core/users/user_cache.dart';
import '../notifications/notifications_screen.dart' show ago;
import '../presence/user_avatar.dart';
import '../profile/user_profile_screen.dart';
import 'post_service.dart';

/// One post: who wrote it, when, the text and a like button.
class PostTile extends StatelessWidget {
  final Post post;
  final String me;
  final PostService service;

  const PostTile({
    super.key,
    required this.post,
    required this.me,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final liked = post.likedBy.contains(me);
    return AppCard(
      child: UserBuilder(
        userId: post.authorId,
        builder: (context, data) {
          final name = data?['name'] as String? ?? '…';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(
                    userId: post.authorId,
                    name: name,
                    photoUrl: data?['photoUrl'] as String? ?? '',
                    size: 40,
                    presence: false,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              UserProfileScreen(userId: post.authorId),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.body(14.5, weight: FontWeight.w700),
                          ),
                          Text(
                            ago(post.createdAt, DateTime.now()),
                            style: AppType.body(
                              12,
                            ).copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (post.kind == PostKind.job) AppTag(context.tr('Job')),
                  if (post.authorId == me)
                    PopupMenuButton<String>(
                      tooltip: 'More',
                      icon: Icon(
                        LucideIcons.ellipsis,
                        size: 20,
                        color: c.textMuted,
                      ),
                      onSelected: (_) => service.delete(post.id),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(context.tr('Delete')),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(post.text, style: AppType.body(15, height: 1.5)),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () =>
                      service.toggleLike(post.id, me, liked: liked),
                  icon: Icon(
                    LucideIcons.heart,
                    size: 18,
                    color: liked ? c.danger : c.textMuted,
                  ),
                  label: Text(
                    '${post.likedBy.length}',
                    style: TextStyle(color: liked ? c.danger : c.textMuted),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bottom sheet to write a post or a job post.
Future<void> showNewPost(BuildContext context, PostService service) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _NewPost(service: service),
    ),
  );
}

class _NewPost extends StatefulWidget {
  final PostService service;

  const _NewPost({required this.service});

  @override
  State<_NewPost> createState() => _NewPostState();
}

class _NewPostState extends State<_NewPost> {
  final _text = TextEditingController();
  var _kind = PostKind.post;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.service.create(
        authorId: FirebaseAuth.instance.currentUser!.uid,
        kind: _kind,
        text: _text.text,
      );
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not post: $e')));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('New post'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              AppChip(
                label: context.tr('Post'),
                selected: _kind == PostKind.post,
                onTap: () => setState(() => _kind = PostKind.post),
              ),
              const SizedBox(width: 8),
              AppChip(
                label: context.tr('Job'),
                selected: _kind == PostKind.job,
                onTap: () => setState(() => _kind = PostKind.job),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            maxLength: kPostLimit,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: _kind == PostKind.job
                  ? 'Role, company, how to apply'
                  : 'Share something with the community',
            ),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: context.tr('Publish'),
            expand: true,
            loading: _busy,
            onPressed: _text.text.trim().isEmpty ? null : _publish,
          ),
        ],
      ),
    );
  }
}

/// The home card: the latest posts, a way to write one and a link to all.
class FeedCard extends StatefulWidget {
  final VoidCallback onSeeAll;

  const FeedCard({super.key, required this.onSeeAll});

  @override
  State<FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends State<FeedCard> {
  final _service = PostService();
  late final _posts = _service.latest(limit: 3);
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: SectionLabel(context.tr('Community'))),
            TextButton(
              onPressed: () => showNewPost(context, _service),
              child: Text(context.tr('New post')),
            ),
            TextButton(
              onPressed: widget.onSeeAll,
              child: Text(context.tr('See all')),
            ),
          ],
        ),
        StreamBuilder<List<Post>>(
          stream: _posts,
          builder: (context, snapshot) {
            final posts = snapshot.data ?? const <Post>[];
            if (posts.isEmpty) {
              return AppCard(
                child: Text(
                  snapshot.hasError
                      ? 'Could not load the feed'
                      : 'No posts yet. Be the first.',
                  style: AppType.body(14),
                ),
              );
            }
            return Column(
              children: [
                for (final post in posts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PostTile(post: post, me: _me, service: _service),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
