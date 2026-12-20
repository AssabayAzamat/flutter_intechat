import '../../core/l10n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/media/pickers.dart';
import '../../core/ui/avatar.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/fields.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../../core/users/user_cache.dart';
import '../presence/user_avatar.dart';
import '../profile/user_profile_screen.dart';
import '../search/presentation/user_search_screen.dart';
import 'data/message_service.dart';

class GroupInfoScreen extends StatefulWidget {
  final String chatId;

  const GroupInfoScreen({super.key, required this.chatId});

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  final MessageService _service = MessageService();
  final String _me = FirebaseAuth.instance.currentUser!.uid;
  late final _group = _service.chatDocStream(widget.chatId);
  bool _busy = false;

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm(
    String title,
    String body,
    String action, {
    bool danger = true,
  }) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: danger
                ? TextButton.styleFrom(
                    foregroundColor: context.colors.dangerText,
                  )
                : null,
            child: Text(action),
          ),
        ],
      ),
    );
    return answer == true;
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      _say('$failure: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    if (!await _confirm(
      'Leave group?',
      'Are you sure you want to leave this group?',
      'Leave',
    )) {
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await _service.leaveGroup(chatId: widget.chatId);
      // Back to the chat list: the chat and this screen are removed.
      navigator.popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      _say('Error leaving group: $e');
    }
  }

  Future<void> _changePhoto() => _run(() async {
    final image = await pickImage(ImageSource.gallery, maxSide: 512);
    if (image == null) return;
    await _service.setGroupIcon(widget.chatId, image);
  }, 'Could not change the photo');

  Future<void> _edit(String name, String description) async {
    final nameController = TextEditingController(text: name);
    final descriptionController = TextEditingController(text: description);
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Edit group'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(label: 'Group name', controller: nameController),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Description',
                controller: descriptionController,
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    );
    final newName = nameController.text.trim();
    final newDescription = descriptionController.text.trim();
    nameController.dispose();
    descriptionController.dispose();
    if (save != true || newName.isEmpty) return;

    await _run(() async {
      await _service.updateGroupInfo(
        chatId: widget.chatId,
        name: newName,
        description: newDescription,
      );
      _say('Group info updated');
    }, 'Error updating info');
  }

  void _addPeople(List<String> current) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserSearchScreen(
          isSelectionMode: true,
          excludedUserIds: current,
          onUsersSelected: (users) {
            if (users.isEmpty) return;
            _run(() async {
              for (final user in users) {
                await _service.addParticipant(
                  chatId: widget.chatId,
                  userId: user.id,
                );
              }
              _say('${users.length} participants added');
            }, 'Error adding participants');
          },
        ),
      ),
    );
  }

  Future<void> _toggleMute(bool muted) => _run(
    () => _service.toggleMute(chatId: widget.chatId, isMuted: !muted),
    'Could not change notifications',
  );

  Future<void> _removeMember(String userId, String name) async {
    if (!await _confirm(
      'Remove user?',
      'Are you sure you want to remove $name?',
      'Remove',
    )) {
      return;
    }
    await _run(
      () => _service.removeParticipant(chatId: widget.chatId, userId: userId),
      'Error',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _group,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const EmptyState(
              icon: LucideIcons.circleAlert,
              message: 'This group is no longer available',
            );
          }
          final data = snapshot.data?.data();
          if (data == null) {
            return snapshot.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    icon: LucideIcons.circleAlert,
                    message: 'Group not found',
                  );
          }
          return _content(context, data);
        },
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> data) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final participants = List<String>.from(data['participants'] ?? []);
    final admins = List<String>.from(data['admins'] ?? []);
    final map = Map<String, dynamic>.from(data['participantsMap'] ?? {});
    final name = data['groupName'] as String? ?? 'Unnamed Group';
    final icon = data['groupIcon'] as String? ?? '';
    final description = data['groupDescription'] as String? ?? '';
    final isAdmin = admins.contains(_me);
    final muted =
        (data['userSettings']?[_me] as Map<String, dynamic>?)?['isMuted'] ==
        true;
    final created = data['createdBy'] == _me ? ' · created by you' : '';

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.chevronLeft),
        ),
        title: Text('Group info', style: text.titleLarge),
        actions: [
          if (isAdmin)
            TextButton(
              onPressed: _busy ? null : () => _edit(name, description),
              child: const Text('Edit'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_busy) const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Center(
                child: AppAvatar(
                  name: name,
                  photoUrl: icon,
                  size: 96,
                  ink: true,
                  icon: LucideIcons.users,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                textAlign: TextAlign.center,
                style: text.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Group · ${participants.length} members$created',
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  _tile(
                    context,
                    muted ? LucideIcons.bellOff : LucideIcons.bell,
                    muted ? 'Unmute' : 'Mute',
                    _busy ? null : () => _toggleMute(muted),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 10),
                    _tile(
                      context,
                      LucideIcons.userPlus,
                      'Add',
                      _busy ? null : () => _addPeople(participants),
                    ),
                    const SizedBox(width: 10),
                    _tile(
                      context,
                      LucideIcons.camera,
                      'Photo',
                      _busy ? null : _changePhoto,
                    ),
                  ],
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 20),
                const SectionLabel('Description'),
                const SizedBox(height: 8),
                AppCard(child: Text(description, style: text.bodyMedium)),
              ],
              const SizedBox(height: 20),
              SectionLabel('Members · ${participants.length}'),
              const SizedBox(height: 8),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (isAdmin)
                      ListTile(
                        onTap: _busy ? null : () => _addPeople(participants),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.primarySoft,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(LucideIcons.plus, color: c.link),
                        ),
                        title: Text(
                          'Add participants',
                          style: AppType.body(
                            15,
                            weight: FontWeight.w600,
                          ).copyWith(color: c.link),
                        ),
                      ),
                    for (final id in participants)
                      _member(
                        context,
                        id: id,
                        fallback: Map<String, dynamic>.from(map[id] ?? {}),
                        admin: admins.contains(id),
                        viewerIsAdmin: isAdmin,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Leave group',
                kind: AppButtonKind.outline,
                icon: LucideIcons.logOut,
                expand: true,
                onPressed: _busy ? null : _leave,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback? onTap,
  ) {
    final c = context.colors;
    return Expanded(
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: onTap == null ? c.textFaint : c.link,
                ),
                const SizedBox(height: 6),
                Text(label, style: AppType.body(13, weight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _member(
    BuildContext context, {
    required String id,
    required Map<String, dynamic> fallback,
    required bool admin,
    required bool viewerIsAdmin,
  }) {
    final c = context.colors;
    final me = id == _me;
    return UserBuilder(
      userId: id,
      builder: (context, data) {
        final profile = data ?? fallback;
        final name = profile['name'] as String? ?? 'Unknown';
        final username = profile['username'] as String? ?? '';
        return ListTile(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => UserProfileScreen(
                userId: id,
                userName: name,
                photoUrl: profile['photoUrl'] as String?,
              ),
            ),
          ),
          leading: UserAvatar(
            userId: id,
            name: name,
            photoUrl: profile['photoUrl'] as String? ?? '',
            size: 40,
          ),
          title: Text(
            me ? 'You' : name,
            style: AppType.body(15, weight: FontWeight.w600),
          ),
          subtitle: username.isEmpty
              ? null
              : Text(
                  '@$username',
                  style: AppType.mono(12.5).copyWith(color: c.textMuted),
                ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (admin) const AppTag('Admin'),
              if (viewerIsAdmin && !me)
                PopupMenuButton<String>(
                  tooltip: 'Manage $name',
                  onSelected: (value) {
                    if (value == 'remove') {
                      _removeMember(id, name);
                    } else {
                      _run(
                        () => _service.toggleAdmin(
                          chatId: widget.chatId,
                          userId: id,
                          makeAdmin: !admin,
                        ),
                        'Error',
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'admin',
                      child: Text(admin ? 'Dismiss as admin' : 'Make admin'),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text(
                        'Remove from group',
                        style: TextStyle(color: c.dangerText),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
