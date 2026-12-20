import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../auth/models/user_model.dart';
import '../chat/data/message_service.dart';
import '../chat/chat_screen.dart';
import '../../core/media/attachment.dart';
import '../../core/media/pickers.dart';

class CreateGroupScreen extends StatefulWidget {
  final Map<String, UserModel> selectedUsers;

  const CreateGroupScreen({super.key, required this.selectedUsers});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  PickedAttachment? _groupImage;
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await pickImage(ImageSource.gallery, maxSide: 512);
    if (image != null && mounted) {
      setState(() => _groupImage = image);
    }
  }

  Future<void> _createGroup() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      final messageService = MessageService();

      // Get participant IDs
      final participantIds = widget.selectedUsers.keys.toList();

      final groupId = await messageService.createGroupChat(
        groupName: _nameController.text.trim(),
        participantIds: participantIds,
        description: _descriptionController.text.trim(),
      );

      // Uploaded afterwards: storage.rules need the group and its admin.
      var groupIconUrl = '';
      if (_groupImage != null) {
        try {
          groupIconUrl = await messageService.setGroupIcon(
            groupId,
            _groupImage!,
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Group created without a photo: $e')),
            );
          }
        }
      }

      if (mounted) {
        // Navigate to the group chat
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              chatId: groupId,
              otherUserId: '', // Empty for groups
              otherUserName: _nameController.text.trim(),
              otherUserPhotoUrl: groupIconUrl,
            ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isCreating = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error creating group: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1929),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1929),
        title: const Text('New Group'),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _isCreating ? null : _createGroup,
            child: Text(
              'Create',
              style: TextStyle(
                color: _isCreating ? Colors.grey : const Color(0xFF2196F3),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: _isCreating
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2196F3)),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Group Photo Section
                  Center(
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF1A2332),
                          image: _groupImage != null
                              ? DecorationImage(
                                  image: MemoryImage(_groupImage!.bytes),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _groupImage == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.camera_alt,
                                    color: Color(0xFF2196F3),
                                    size: 40,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Add\nGroup Photo',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Group Name
                  TextFormField(
                    controller: _nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Group name (required)',
                      labelStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF1A2332),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2196F3),
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a group name';
                      }
                      if (value.trim().length < 3) {
                        return 'Group name must be at least 3 characters';
                      }
                      if (value.trim().length > 25) {
                        return 'Group name must be less than 25 characters';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Group Description
                  TextFormField(
                    controller: _descriptionController,
                    style: const TextStyle(color: Colors.white),
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Description (optional)',
                      labelStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF1A2332),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2196F3),
                          width: 2,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Participants Header
                  Row(
                    children: [
                      const Icon(Icons.people, color: Colors.grey, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'PARTICIPANTS (${widget.selectedUsers.length + 1})',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Participants List
                  ...widget.selectedUsers.values.map((user) {
                    return Card(
                      color: const Color(0xFF1A2332),
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundImage: user.photoUrl.isNotEmpty
                              ? NetworkImage(user.photoUrl)
                              : NetworkImage(
                                      'https://i.pravatar.cc/150?img=${user.id.hashCode % 70}',
                                    )
                                    as ImageProvider,
                        ),
                        title: Text(
                          user.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          '@${user.username}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
    );
  }
}
