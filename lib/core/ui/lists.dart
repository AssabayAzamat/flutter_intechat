import 'package:flutter/material.dart';

import 'avatar.dart';
import 'buttons.dart';
import 'cards.dart';
import 'chips.dart';
import 'tokens.dart';
import 'type.dart';

class ChatListTile extends StatelessWidget {
  final String name;
  final String seed;
  final String photoUrl;
  final String message;
  final String time;
  final int unread;
  final bool online;
  final bool group;
  final bool selected;
  final VoidCallback? onTap;

  const ChatListTile({
    super.key,
    required this.name,
    required this.message,
    required this.time,
    this.seed = '',
    this.photoUrl = '',
    this.unread = 0,
    this.online = false,
    this.group = false,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fresh = unread > 0;
    return Material(
      color: selected ? c.primarySoft : c.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              AppAvatar(
                name: name,
                seed: seed,
                photoUrl: photoUrl,
                size: 48,
                online: online,
                ink: group,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.body(15, weight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          time,
                          style: AppType.body(
                            12,
                          ).copyWith(color: fresh ? c.link : c.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            message,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.body(
                              14,
                            ).copyWith(color: fresh ? c.text : c.textMuted),
                          ),
                        ),
                        if (fresh) ...[
                          const SizedBox(width: 8),
                          CountPill(unread),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChannelTile extends StatelessWidget {
  final String name;
  final String description;
  final int members;

  /// Null when it is not known.
  final int? online;
  final bool joined;
  final bool busy;
  final VoidCallback? onTap;
  final VoidCallback onToggle;

  const ChannelTile({
    super.key,
    required this.name,
    required this.description,
    required this.members,
    required this.onToggle,
    this.online,
    this.joined = false,
    this.busy = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = avatarTone(name);
    final meta = AppType.body(12.5).copyWith(color: c.textMuted);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tone.background,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(
              '#',
              textScaler: TextScaler.noScaling,
              style: AppType.mono(
                19,
                height: 1,
                weight: FontWeight.w700,
              ).copyWith(color: tone.foreground),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.body(15, weight: FontWeight.w700),
                ),
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.body(13.5).copyWith(color: c.textMuted),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    text: '$members ${members == 1 ? 'member' : 'members'}',
                    children: [
                      if (online != null)
                        TextSpan(
                          text: ' · $online online',
                          style: TextStyle(
                            color: c.successText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  style: meta,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppButton(
            label: joined ? 'Joined' : 'Join',
            kind: joined ? AppButtonKind.soft : AppButtonKind.primary,
            loading: busy,
            onPressed: onToggle,
          ),
        ],
      ),
    );
  }
}
