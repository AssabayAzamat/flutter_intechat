import '../../core/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/feature_flags.dart';
import '../../core/ui/brand.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../../core/users/user_cache.dart';
import '../chat/chat_screen.dart';
import '../chat/data/message_service.dart';
import '../connections/follow_section.dart';
import '../presence/presence.dart';
import '../presence/user_avatar.dart';
import 'edit_profile_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;
  final String? userName; // Shown while the profile loads
  final String? photoUrl;

  const UserProfileScreen({
    super.key,
    required this.userId,
    this.userName,
    this.photoUrl,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  bool _opening = false;

  bool get _mine => widget.userId == FirebaseAuth.instance.currentUser?.uid;

  Future<void> _message(String name, String username, String photo) async {
    setState(() => _opening = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final chatId = await MessageService().getOrCreateChat(
        otherUserId: widget.userId,
        otherUserName: name,
        otherUserPhotoUrl: photo,
        otherUsername: username,
      );
      navigator.push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: chatId,
            otherUserId: widget.userId,
            otherUserName: name,
            otherUserPhotoUrl: photo,
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not open chat: $e')),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: UserBuilder(
        userId: widget.userId,
        builder: (context, data) {
          if (data == null) {
            return Stack(
              children: [
                const Center(child: CircularProgressIndicator()),
                _backButton(context),
              ],
            );
          }
          final name = data['name'] as String? ?? widget.userName ?? 'Unknown';
          final username = data['username'] as String? ?? '';
          final bio = data['bio'] as String? ?? '';
          final photo = data['photoUrl'] as String? ?? widget.photoUrl ?? '';
          return _page(
            context,
            name,
            username,
            bio,
            photo,
            headline: data['headline'] as String? ?? '',
            skills: List<String>.from(data['skills'] ?? const []),
          );
        },
      ),
    );
  }

  Widget _backButton(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: AppIconButton(
        icon: LucideIcons.chevronLeft,
        label: context.tr('Back'),
        onPressed: () => Navigator.pop(context),
      ),
    ),
  );

  Widget _page(
    BuildContext context,
    String name,
    String username,
    String bio,
    String photo, {
    String headline = '',
    List<String> skills = const [],
  }) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // The cover: shapes at the edges, the avatar below them.
            SizedBox(
              height: 190,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Container(color: c.ink, child: const HeroShapes()),
                  ),
                  Positioned(
                    left: 20,
                    bottom: -42,
                    child: UserAvatar(
                      userId: widget.userId,
                      name: name,
                      photoUrl: photo,
                      size: 84,
                      ringColor: c.background,
                    ),
                  ),
                  _backButton(context),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 54, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: text.headlineMedium),
                  if (username.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '@$username',
                      style: AppType.mono(13.5).copyWith(color: c.textMuted),
                    ),
                  ],
                  if (kEnableProfileSkills && headline.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(headline, style: text.bodyMedium),
                  ],
                  const SizedBox(height: 6),
                  PresenceText(userId: widget.userId),
                  if (kEnableConnections) ...[
                    const SizedBox(height: 12),
                    FollowSection(
                      me: FirebaseAuth.instance.currentUser?.uid ?? '',
                      userId: widget.userId,
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (_mine)
                    AppButton(
                      label: context.tr('Edit profile'),
                      icon: LucideIcons.pencil,
                      kind: AppButtonKind.outline,
                      expand: true,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      ),
                    )
                  else
                    AppButton(
                      label: context.tr('Message'),
                      icon: LucideIcons.messageCircle,
                      expand: true,
                      loading: _opening,
                      onPressed: () => _message(name, username, photo),
                    ),
                  if (bio.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionLabel('About'),
                    const SizedBox(height: 8),
                    AppCard(child: Text(bio, style: text.bodyMedium)),
                  ],
                  if (kEnableProfileSkills && skills.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionLabel('Skills'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final s in skills) AppTag(s)],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
