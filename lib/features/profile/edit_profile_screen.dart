import '../../core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/media/pickers.dart';
import '../../core/ui/avatar.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/fields.dart';
import '../../core/ui/tokens.dart';
import '../auth/data/auth_service.dart';
import '../auth/models/user_model.dart';
import '../auth/password_strength.dart';
import '../auth/username.dart';
import '../../core/feature_flags.dart';
import 'skills.dart';

const kBioLimit = 160;

/// Edit the name, username, bio and photo.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _headline = TextEditingController();
  final _skills = TextEditingController();

  UserModel? _user;
  bool _saving = false;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _headline.dispose();
    _skills.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final user = await context.read<AuthService>().getUserDetails();
      if (user == null || !mounted) return;
      setState(() {
        _user = user;
        _name.text = user.name;
        _username.text = user.username;
        _bio.text = user.bio;
        _headline.text = user.headline;
        _skills.text = user.skills.join(', ');
      });
    } catch (e) {
      _say('Could not load your profile: $e');
    }
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changePhoto() async {
    final image = await pickImage(ImageSource.gallery, maxSide: 1024);
    if (image == null || !mounted) return;
    final auth = context.read<AuthService>();
    setState(() => _uploading = true);
    try {
      final url = await auth.uploadProfilePhoto(image);
      if (!mounted) return;
      final user = _user!;
      setState(() {
        _user = UserModel(
          id: user.id,
          email: user.email,
          name: user.name,
          username: user.username,
          bio: user.bio,
          photoUrl: url,
          techStack: user.techStack,
          createdAt: user.createdAt,
          lastSeen: user.lastSeen,
          headline: user.headline,
          skills: user.skills,
        );
      });
      _say('Profile photo updated');
    } catch (e) {
      _say('Error uploading photo: ${authMessage(e)}');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await auth.updateProfile(
        name: _name.text.trim(),
        bio: _bio.text.trim(),
        username: normalizeUsername(_username.text),
        headline: kEnableProfileSkills ? _headline.text.trim() : null,
        skills: kEnableProfileSkills ? parseSkills(_skills.text) : null,
      );
      navigator.pop();
      _say('Profile updated');
    } catch (e) {
      // A taken username is reported by the update itself.
      _say('Error: ${authMessage(e)}');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final user = _user;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 96,
        leading: Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('Cancel')),
          ),
        ),
        centerTitle: true,
        title: Text(context.tr('Edit profile'), style: text.titleLarge),
        actions: [
          TextButton(
            onPressed: _saving || user == null ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.tr('Save')),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Center(child: _photo(context, user)),
                    const SizedBox(height: 12),
                    Center(
                      child: AppButton(
                        label: context.tr('Change photo'),
                        kind: AppButtonKind.soft,
                        loading: _uploading,
                        onPressed: _changePhoto,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          AppTextField(
                            label: context.tr('Display name'),
                            controller: _name,
                            icon: LucideIcons.user,
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? 'Please enter your name'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: context.tr('Username'),
                            hint: 'john_doe',
                            controller: _username,
                            username: true,
                            validator: validateUsername,
                          ),
                          const SizedBox(height: 16),
                          if (kEnableProfileSkills) ...[
                            AppTextField(
                              label: context.tr('Headline'),
                              hint: 'Flutter developer at ...',
                              controller: _headline,
                              maxLength: kHeadlineLimit,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: context.tr('Skills'),
                              hint:
                                  'Flutter, Dart, Firebase (up to $kMaxSkills)',
                              controller: _skills,
                            ),
                            const SizedBox(height: 16),
                          ],
                          AppTextField(
                            label: context.tr('Bio'),
                            controller: _bio,
                            maxLines: 4,
                            maxLength: kBioLimit,
                            onChanged: (_) => setState(() {}),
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

  Widget _photo(BuildContext context, UserModel user) {
    final c = context.colors;
    return SizedBox.square(
      dimension: 104,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AppAvatar(
              name: user.name,
              seed: user.id,
              photoUrl: user.photoUrl,
              size: 104,
            ),
          ),
          if (_uploading)
            const Positioned.fill(
              child: Center(child: CircularProgressIndicator()),
            ),
          Positioned(
            right: -4,
            bottom: -4,
            child: Semantics(
              button: true,
              label: context.tr('Change photo'),
              child: InkWell(
                onTap: _uploading ? null : _changePhoto,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.surface, width: 3),
                  ),
                  child: const Icon(
                    LucideIcons.camera,
                    size: 17,
                    color: AppColors.onFill,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
