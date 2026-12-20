import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/users/user_cache.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../auth/data/auth_service.dart';
import '../../../profile/edit_profile_screen.dart';
import '../../../settings/presentation/settings_screen.dart';

enum _Action { edit, settings, logOut }

/// Greeting with the user's photo; opens the account menu.
class ProfileMenu extends StatelessWidget {
  const ProfileMenu({super.key});

  Future<void> _run(BuildContext context, _Action action) async {
    final navigator = Navigator.of(context);
    switch (action) {
      case _Action.edit:
        await navigator.push(
          MaterialPageRoute(builder: (_) => const EditProfileScreen()),
        );
      case _Action.settings:
        await navigator.push(
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        );
      case _Action.logOut:
        final auth = context.read<AuthService>();
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Log Out'),
            content: const Text('Are you sure you want to log out?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Log Out'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        navigator.popUntil((route) => route.isFirst);
        await auth.signOut();
    }
  }

  PopupMenuItem<_Action> _item(
    _Action value,
    IconData icon,
    String label, [
    Color? color,
  ]) => PopupMenuItem(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: color)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.brightness == Brightness.dark
        ? const Color(0xFFB0BEC5)
        : Colors.grey;

    return PopupMenuButton<_Action>(
      tooltip: 'Account',
      position: PopupMenuPosition.under,
      onSelected: (action) => _run(context, action),
      itemBuilder: (context) => [
        _item(_Action.edit, Icons.edit_outlined, 'Edit Profile'),
        _item(_Action.settings, Icons.settings_outlined, 'Settings'),
        const PopupMenuDivider(),
        _item(_Action.logOut, Icons.logout, 'Log Out', Colors.red),
      ],
      child: UserBuilder(
        userId: FirebaseAuth.instance.currentUser!.uid,
        builder: (context, data) {
          final name = data?['name'] as String?;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF2196F3), width: 2),
                ),
                child: Avatar(
                  name: name ?? '',
                  photoUrl: data?['photoUrl'] as String? ?? '',
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    Text(
                      name ?? 'Loading...',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.titleLarge?.color,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.keyboard_arrow_down, size: 20, color: secondary),
            ],
          );
        },
      ),
    );
  }
}
