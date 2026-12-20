import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/buttons.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import 'connection_service.dart';

/// "12 followers · 3 following" and, on someone else's profile, Follow.
class FollowSection extends StatefulWidget {
  final String me;
  final String userId;
  final ConnectionService? service;

  const FollowSection({
    super.key,
    required this.me,
    required this.userId,
    this.service,
  });

  @override
  State<FollowSection> createState() => _FollowSectionState();
}

class _FollowSectionState extends State<FollowSection> {
  late final _service = widget.service ?? ConnectionService();
  late Future<(int, int)> _counts = _load();
  bool _busy = false;

  bool get _mine => widget.me == widget.userId;

  Future<(int, int)> _load() async => (
    await _service.followers(widget.userId),
    await _service.following(widget.userId),
  );

  Future<void> _toggle(bool following) async {
    setState(() => _busy = true);
    try {
      following
          ? await _service.unfollow(widget.me, widget.userId)
          : await _service.follow(widget.me, widget.userId);
      if (mounted) setState(() => _counts = _load());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not update: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<(int, int)>(
          future: _counts,
          builder: (context, snapshot) {
            final counts = snapshot.data;
            return Text(
              counts == null
                  ? ' '
                  : '${counts.$1} ${counts.$1 == 1 ? 'follower' : 'followers'}'
                        ' · ${counts.$2} following',
              style: AppType.body(13.5).copyWith(color: c.textMuted),
            );
          },
        ),
        if (!_mine) ...[
          const SizedBox(height: 12),
          StreamBuilder<bool>(
            stream: _service.isFollowing(widget.me, widget.userId),
            builder: (context, snapshot) {
              final following = snapshot.data ?? false;
              return AppButton(
                label: following ? 'Following' : 'Follow',
                icon: following ? LucideIcons.check : LucideIcons.userPlus,
                kind: following ? AppButtonKind.soft : AppButtonKind.outline,
                expand: true,
                loading: _busy,
                onPressed: snapshot.hasData ? () => _toggle(following) : null,
              );
            },
          ),
        ],
      ],
    );
  }
}
