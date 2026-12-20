import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/media/attachment.dart';
import '../../core/media/pickers.dart';
import '../../core/ui/avatar.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/fields.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../auth/models/user_model.dart';
import 'chat_screen.dart';
import 'data/message_service.dart';

class CreateGroupScreen extends StatefulWidget {
  final Map<String, UserModel> selectedUsers;

  const CreateGroupScreen({super.key, required this.selectedUsers});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  PickedAttachment? _image;
  bool _creating = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await pickImage(ImageSource.gallery, maxSide: 512);
    if (image != null && mounted) setState(() => _image = image);
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _creating = true);
    try {
      final service = MessageService();
      final groupId = await service.createGroupChat(
        groupName: _name.text.trim(),
        participantIds: widget.selectedUsers.keys.toList(),
        description: _description.text.trim(),
      );

      // Uploaded afterwards: storage.rules need the group and its admin.
      var iconUrl = '';
      if (_image != null) {
        try {
          iconUrl = await service.setGroupIcon(groupId, _image!);
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Group created without a photo: $e')),
            );
          }
        }
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: groupId,
            otherUserId: '', // Empty for groups
            otherUserName: _name.text.trim(),
            otherUserPhotoUrl: iconUrl,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _creating = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error creating group: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final people = widget.selectedUsers.values.toList();

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.chevronLeft),
        ),
        title: Text('New group', style: text.titleLarge),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Center(child: _photo(context)),
                      const SizedBox(height: 8),
                      Center(
                        child: Text('Photo is optional', style: text.bodySmall),
                      ),
                      const SizedBox(height: 24),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            AppTextField(
                              label: 'Group name',
                              hint: 'e.g. Flutter mentors',
                              controller: _name,
                              maxLength: 25,
                              validator: (value) {
                                final name = (value ?? '').trim();
                                if (name.isEmpty) {
                                  return 'Please enter a group name';
                                }
                                if (name.length < 3) {
                                  return 'Group name must be at least 3 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Description (optional)',
                              controller: _description,
                              maxLines: 3,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SectionLabel('Members · ${people.length + 1}'),
                      const SizedBox(height: 8),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _member('You', '', '', 'Admin', me: true),
                            for (final user in people)
                              _member(
                                user.name,
                                user.id,
                                user.photoUrl,
                                'Member',
                                username: user.username,
                              ),
                            ListTile(
                              onTap: () => Navigator.pop(context),
                              leading: Icon(LucideIcons.plus, color: c.link),
                              title: Text(
                                'Add more',
                                style: AppType.body(
                                  15,
                                  weight: FontWeight.w600,
                                ).copyWith(color: c.link),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.divider)),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: AppButton(
                    label: 'Create group',
                    expand: true,
                    loading: _creating,
                    onPressed: _create,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photo(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Add group photo',
      child: InkWell(
        onTap: _pickImage,
        borderRadius: BorderRadius.circular(32),
        child: SizedBox.square(
          dimension: 100,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: _image == null
                    ? DecoratedBox(
                        decoration: ShapeDecoration(
                          color: c.primarySoft,
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(32),
                            side: BorderSide(
                              color: c.primarySoftBorder,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Icon(LucideIcons.users, color: c.link, size: 34),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: Image.memory(_image!.bytes, fit: BoxFit.cover),
                      ),
              ),
              Positioned(
                right: -6,
                bottom: -6,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.surface, width: 3),
                  ),
                  child: const Icon(
                    LucideIcons.plus,
                    size: 18,
                    color: AppColors.onFill,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _member(
    String name,
    String id,
    String photoUrl,
    String role, {
    String? username,
    bool me = false,
  }) {
    final c = context.colors;
    return ListTile(
      leading: AppAvatar(name: name, seed: id, photoUrl: photoUrl, size: 40),
      title: Text(name, style: AppType.body(15, weight: FontWeight.w600)),
      subtitle: username == null
          ? null
          : Text(
              '@$username',
              style: AppType.mono(12.5).copyWith(color: c.textMuted),
            ),
      trailing: Text(
        role,
        style: AppType.body(
          12.5,
          weight: FontWeight.w600,
        ).copyWith(color: me ? c.link : c.textMuted),
      ),
    );
  }
}
