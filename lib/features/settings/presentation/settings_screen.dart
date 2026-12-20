import '../../../core/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/feature_flags.dart';
import '../../../core/theme.dart';
import '../../../core/ui/avatar.dart';
import '../../../core/ui/brand.dart';
import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../../../core/users/user_cache.dart';
import '../../ai_advisor/data/ai_service.dart';
import '../../ai_advisor/presentation/ai_chat_screen.dart';
import '../../auth/data/auth_service.dart';
import '../../conference/data/conference_service.dart';
import '../../events/my_schedule_screen.dart';
import '../../notifications/notifications_screen.dart';
import '../../profile/edit_profile_screen.dart';
import '../../profile/user_profile_screen.dart';
import '../../lounges/lounge_service.dart';
import '../../reminders/reminder_service.dart';
import '../../lounges/lounges_screen.dart';
import 'change_password_screen.dart';

/// "Me": the account, what is planned, preferences and signing out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _me = FirebaseAuth.instance.currentUser!.uid;
  late final _scheduled = ConferenceService().getUserInterestedUpcomingEvents(
    _me,
    limit: 50,
  );
  final _aiConfigured = AiService.isConfigured();

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  final _reminderService = ReminderService();
  bool _reminders = false;
  bool _remindersBusy = false;

  @override
  void initState() {
    super.initState();
    if (ReminderService.supported) {
      _reminderService
          .isEnabled(_me)
          .then((on) {
            if (mounted) setState(() => _reminders = on);
          })
          .catchError((Object _) {});
    }
  }

  Future<void> _setReminders(bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _remindersBusy = true);
    try {
      if (on) {
        final ok = await _reminderService.enable(_me);
        if (!ok) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Allow notifications in the browser or phone settings',
              ),
            ),
          );
        }
        if (mounted) setState(() => _reminders = ok);
      } else {
        await _reminderService.disable(_me);
        if (mounted) setState(() => _reminders = false);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not change: $e')));
    } finally {
      if (mounted) setState(() => _remindersBusy = false);
    }
  }

  Future<void> _pickLanguage() async {
    final notifier = context.read<LocaleNotifier>();
    final current = Localizations.localeOf(context).languageCode;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final language in kLanguages)
              ListTile(
                title: Text(language.name),
                trailing: language.code == current
                    ? const Icon(LucideIcons.check)
                    : null,
                onTap: () => Navigator.pop(sheet, language.code),
              ),
          ],
        ),
      ),
    );
    if (picked != null) await notifier.select(picked);
  }

  Future<void> _signOut() async {
    final auth = context.read<AuthService>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.tr('Sign out')),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.dangerText,
            ),
            child: Text(context.tr('Sign out')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // The shell is replaced by the sign-in screen once the session ends.
    navigator.popUntil((route) => route.isFirst);
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final theme = context.watch<ThemeNotifier>();

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Semantics(
                  header: true,
                  child: Text(context.tr('Me'), style: text.headlineLarge),
                ),
                const SizedBox(height: 16),
                _profileCard(context),
                const SizedBox(height: 20),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      StreamBuilder(
                        stream: _scheduled,
                        builder: (context, snapshot) => _row(
                          LucideIcons.calendarDays,
                          'My schedule',
                          trailing: snapshot.hasData
                              ? '${snapshot.data!.length}'
                              : null,
                          onTap: () => _open(const MyScheduleScreen()),
                        ),
                      ),
                      FutureBuilder<bool>(
                        future: kEnableLounges
                            ? LiveKitApi.isConfigured()
                            : Future.value(false),
                        builder: (context, snapshot) => snapshot.data == true
                            ? _row(
                                LucideIcons.audioLines,
                                context.tr('Lounges'),
                                onTap: () => _open(const LoungesScreen()),
                              )
                            : const SizedBox.shrink(),
                      ),
                      FutureBuilder<bool>(
                        future: _aiConfigured,
                        builder: (context, snapshot) => snapshot.data == true
                            ? _row(
                                LucideIcons.sparkles,
                                'AI advisor',
                                onTap: () => _open(const AiChatScreen()),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _row(
                        LucideIcons.bell,
                        'Notifications',
                        onTap: () => _open(const NotificationsScreen()),
                      ),
                      _row(
                        LucideIcons.lockKeyhole,
                        'Change password',
                        onTap: () => _open(const ChangePasswordScreen()),
                      ),
                      if (ReminderService.supported)
                        SwitchListTile(
                          value: _reminders,
                          onChanged: _remindersBusy ? null : _setReminders,
                          secondary: Icon(
                            LucideIcons.bellRing,
                            color: c.textMuted,
                          ),
                          title: Text(
                            context.tr('Event reminders'),
                            style: AppType.body(15, weight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            context.tr(
                              '15 minutes before an event you starred',
                            ),
                          ),
                        ),
                      SwitchListTile(
                        value: theme.isDark,
                        onChanged: (_) => theme.toggleTheme(),
                        secondary: Icon(LucideIcons.moon, color: c.textMuted),
                        title: Text(
                          'Dark mode',
                          style: AppType.body(15, weight: FontWeight.w600),
                        ),
                      ),
                      if (kEnableLanguages)
                        _row(
                          LucideIcons.languages,
                          context.tr('Language'),
                          trailing: kLanguages
                              .firstWhere(
                                (l) =>
                                    l.code ==
                                    Localizations.localeOf(
                                      context,
                                    ).languageCode,
                                orElse: () => kLanguages.first,
                              )
                              .name,
                          onTap: _pickLanguage,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: context.tr('Sign out'),
                  kind: AppButtonKind.outline,
                  icon: LucideIcons.logOut,
                  expand: true,
                  onPressed: _signOut,
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text('InteChat 1.0.0 (Beta)', style: text.bodySmall),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileCard(BuildContext context) {
    final c = context.colors;
    return UserBuilder(
      userId: _me,
      builder: (context, data) {
        final name = data?['name'] as String? ?? '';
        final username = data?['username'] as String? ?? '';
        final bio = data?['bio'] as String? ?? '';
        return Container(
          decoration: BoxDecoration(
            color: c.ink,
            borderRadius: BorderRadius.circular(AppRadius.block),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              const Positioned.fill(child: HeroShapes()),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppAvatar(
                      name: name,
                      seed: _me,
                      photoUrl: data?['photoUrl'] as String? ?? '',
                      size: 64,
                      ringColor: c.ink,
                    ),
                    const SizedBox(height: 14),
                    // The shapes sit on the right; the text keeps to the left.
                    FractionallySizedBox(
                      widthFactor: 0.7,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isEmpty ? '…' : name,
                            style: AppType.heading(
                              22,
                            ).copyWith(color: AppColors.onInk),
                          ),
                          if (username.isNotEmpty)
                            Text(
                              '@$username',
                              style: AppType.mono(
                                13.5,
                              ).copyWith(color: AppColors.onInkMuted),
                            ),
                          if (bio.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              bio,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.body(
                                13.5,
                              ).copyWith(color: AppColors.onInkMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton(
                          onPressed: () => _open(const EditProfileScreen()),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.onInk,
                            foregroundColor: c.ink,
                          ),
                          child: Text(context.tr('Edit profile')),
                        ),
                        FilledButton(
                          onPressed: () =>
                              _open(UserProfileScreen(userId: _me)),
                          style: FilledButton.styleFrom(
                            backgroundColor: c.ink2,
                            foregroundColor: AppColors.onInk,
                          ),
                          child: Text(context.tr('View public profile')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(
    IconData icon,
    String label, {
    String? trailing,
    required VoidCallback onTap,
  }) {
    final c = context.colors;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: c.textMuted),
      title: Text(label, style: AppType.body(15, weight: FontWeight.w600)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null)
            Text(
              trailing,
              style: AppType.body(14).copyWith(color: c.textMuted),
            ),
          const SizedBox(width: 4),
          Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
        ],
      ),
    );
  }
}
