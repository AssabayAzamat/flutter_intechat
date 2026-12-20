import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/tokens.dart';
import 'feed_widgets.dart';
import 'post_service.dart';

/// The community feed.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _service = PostService();
  late final _posts = _service.latest(limit: 50);
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';
  PostKind? _kind;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          context.tr('Feed'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showNewPost(context, _service),
        icon: const Icon(LucideIcons.pencil),
        label: Text(context.tr('New post')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AppChip(
                      label: context.tr('All'),
                      selected: _kind == null,
                      onTap: () => setState(() => _kind = null),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: context.tr('Posts'),
                      selected: _kind == PostKind.post,
                      onTap: () => setState(() => _kind = PostKind.post),
                    ),
                    const SizedBox(width: 8),
                    AppChip(
                      label: context.tr('Jobs'),
                      selected: _kind == PostKind.job,
                      onTap: () => setState(() => _kind = PostKind.job),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Post>>(
                  stream: _posts,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return EmptyState(
                        icon: LucideIcons.circleAlert,
                        message: 'Could not load the feed: ${snapshot.error}',
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final posts = only(snapshot.data!, _kind);
                    if (posts.isEmpty) {
                      return const EmptyState(
                        icon: LucideIcons.newspaper,
                        message: 'Nothing here yet. Write the first post.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: posts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) =>
                          PostTile(post: posts[i], me: _me, service: _service),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
