import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/media/pickers.dart';
import 'data/message_service.dart';
import '../user_search_screen.dart';
import 'user_profile_screen.dart';

class GroupInfoScreen extends StatefulWidget {
  final String chatId;

  const GroupInfoScreen({super.key, required this.chatId});

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  final MessageService _messageService = MessageService();
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  bool _isLoading = false;

  void _leaveGroup(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A2332),
        title: const Text(
          'Leave Group?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to leave this group?',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await _messageService.leaveGroup(chatId: widget.chatId);
      if (mounted) {
        // Pop until we're back at the chat list (remove chat screen and info screen)
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error leaving group: $e')));
      }
    }
  }

  Future<void> _changePhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final image = await pickImage(ImageSource.gallery, maxSide: 512);
      if (image == null || !mounted) return;
      setState(() => _isLoading = true);
      await _messageService.setGroupIcon(widget.chatId, image);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not change the photo: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _editGroupInfo(String currentName, String currentDesc) {
    final controllerName = TextEditingController(text: currentName);
    final controllerDesc = TextEditingController(text: currentDesc);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A2332),
        title: const Text(
          'Edit Group Info',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controllerName,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Group Name',
                labelStyle: TextStyle(color: Colors.grey),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controllerDesc,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Description',
                labelStyle: TextStyle(color: Colors.grey),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              if (controllerName.text.trim().isEmpty) return;

              try {
                await FirebaseFirestore.instance
                    .collection('chats')
                    .doc(widget.chatId)
                    .update({
                      'groupName': controllerName.text.trim(),
                      'groupDescription': controllerDesc.text.trim(),
                    });
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Group info updated')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error updating info: $e')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addParticipants(List<String> currentParticipantIds) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserSearchScreen(
          isSelectionMode: true,
          excludedUserIds: currentParticipantIds,
          onUsersSelected: (users) async {
            if (users.isEmpty) return;

            setState(() => _isLoading = true);
            try {
              for (var user in users) {
                await _messageService.addParticipant(
                  chatId: widget.chatId,
                  userId: user.id,
                );
              }
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${users.length} participants added')),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error adding participants: $e')),
                );
              }
            } finally {
              if (mounted) setState(() => _isLoading = false);
            }
          },
        ),
      ),
    );
  }

  void _showParticipantOptions(
    String userId,
    String userName,
    bool isTargetAdmin,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A2332),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                isTargetAdmin ? Icons.remove_moderator : Icons.add_moderator,
                color: Colors.white,
              ),
              title: Text(
                isTargetAdmin ? 'Dismiss as Admin' : 'Make Admin',
                style: const TextStyle(color: Colors.white),
              ),
              onTap: () async {
                Navigator.pop(context);
                try {
                  await _messageService.toggleAdmin(
                    chatId: widget.chatId,
                    userId: userId,
                    makeAdmin: !isTargetAdmin,
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove, color: Colors.red),
              title: const Text(
                'Remove from Group',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () async {
                Navigator.pop(context);
                // Confirm dialog
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: const Color(0xFF1A2332),
                    title: const Text(
                      'Remove User?',
                      style: TextStyle(color: Colors.white),
                    ),
                    content: Text(
                      'Are you sure you want to remove $userName?',
                      style: const TextStyle(color: Colors.grey),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  try {
                    await _messageService.removeParticipant(
                      chatId: widget.chatId,
                      userId: userId,
                    );
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1929),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .doc(widget.chatId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2196F3)),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Group not found'));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final participantsMap = Map<String, dynamic>.from(
            data['participantsMap'] ?? {},
          );
          final participants = List<String>.from(data['participants'] ?? []);
          final admins = List<String>.from(data['admins'] ?? []);

          final groupName = data['groupName'] ?? 'Unnamed Group';
          final groupIcon = data['groupIcon'] ?? '';
          final description = data['groupDescription'] ?? '';

          final isAdmin = admins.contains(_currentUserId);

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 250,
                pinned: true,
                backgroundColor: const Color(0xFF0A1929),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      groupIcon.isNotEmpty
                          ? Image.network(groupIcon, fit: BoxFit.cover)
                          : Container(
                              color: const Color(0xFF1A2332),
                              child: const Icon(
                                Icons.group,
                                size: 100,
                                color: Color(0xFF2196F3),
                              ),
                            ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              const Color(0xFF0A1929).withOpacity(0.8),
                              const Color(0xFF0A1929),
                            ],
                            stops: const [0.6, 0.9, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              groupName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (description.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  description,
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  if (isAdmin)
                    IconButton(
                      tooltip: 'Change photo',
                      icon: const Icon(Icons.camera_alt),
                      onPressed: _isLoading ? null : _changePhoto,
                    ),
                  if (isAdmin)
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _editGroupInfo(groupName, description),
                    ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${participants.length} participants',
                        style: const TextStyle(
                          color: Color(0xFF2196F3),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Add Participant Button (Admin only)
                      if (isAdmin)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF2196F3),
                            child: Icon(Icons.add, color: Colors.white),
                          ),
                          title: const Text(
                            'Add Participants',
                            style: TextStyle(
                              color: Color(0xFF2196F3),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () => _addParticipants(participants),
                        ),
                    ],
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final userId = participants[index];
                  // Use static data as fallback initial data
                  final staticData = participantsMap[userId] ?? {};
                  final isUserAdmin = admins.contains(userId);
                  final isMe = userId == _currentUserId;

                  return _UserListTile(
                    userId: userId,
                    fallbackData: staticData,
                    isUserAdmin: isUserAdmin,
                    isAdmin: isAdmin,
                    isMe: isMe,
                    onManage: (uid, name, isAdmin) =>
                        _showParticipantOptions(uid, name, isAdmin),
                  );
                }, childCount: participants.length),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading
                              ? null
                              : () => _leaveGroup(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.withOpacity(0.1),
                            foregroundColor: Colors.red,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.red,
                                  ),
                                )
                              : const Icon(Icons.exit_to_app),
                          label: Text(_isLoading ? 'Leaving...' : 'Exit Group'),
                        ),
                      ),
                    ],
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

class _UserListTile extends StatelessWidget {
  final String userId;
  final Map<String, dynamic> fallbackData;
  final bool isUserAdmin;
  final bool isAdmin;
  final bool isMe;
  final Function(String, String, bool) onManage;

  const _UserListTile({
    required this.userId,
    required this.fallbackData,
    required this.isUserAdmin,
    required this.isAdmin,
    required this.isMe,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        final userData =
            snapshot.data?.data() as Map<String, dynamic>? ?? fallbackData;

        final name = userData['name'] ?? fallbackData['name'] ?? 'Unknown';
        final photoUrl = userData['photoUrl'] ?? fallbackData['photoUrl'] ?? '';
        final username = userData['username'] ?? fallbackData['username'] ?? '';

        return ListTile(
          leading: CircleAvatar(
            backgroundImage: photoUrl.isNotEmpty
                ? NetworkImage(photoUrl)
                : NetworkImage(
                        'https://i.pravatar.cc/150?img=${name.hashCode % 70}',
                      )
                      as ImageProvider,
          ),
          title: Text(
            isMe ? 'You' : name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: username.isNotEmpty
              ? Text('@$username', style: const TextStyle(color: Colors.grey))
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isUserAdmin)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2332),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFF2196F3)),
                  ),
                  child: const Text(
                    'Admin',
                    style: TextStyle(color: Color(0xFF2196F3), fontSize: 10),
                  ),
                ),
              // Show more icon only if I am admin and target is not me
              if (isAdmin && !isMe)
                IconButton(
                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                  onPressed: () => onManage(userId, name, isUserAdmin),
                ),
            ],
          ),
          // Tap to view profile
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserProfileScreen(
                  userId: userId,
                  userName: name,
                  photoUrl: photoUrl,
                ),
              ),
            );
          },
          // Long press to manage if admin
          onLongPress: (isAdmin && !isMe)
              ? () => onManage(userId, name, isUserAdmin)
              : null,
        );
      },
    );
  }
}
