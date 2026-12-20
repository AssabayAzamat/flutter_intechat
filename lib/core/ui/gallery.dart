import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import '../widgets/message_composer.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'cards.dart';
import 'chips.dart';
import 'events.dart';
import 'fields.dart';
import 'lists.dart';
import 'messages.dart';
import 'tokens.dart';

/// Debug screen with every component, in both themes. Sample data only.
class UiGalleryApp extends StatelessWidget {
  const UiGalleryApp({super.key});

  @override
  Widget build(BuildContext context) =>
      const MaterialApp(debugShowCheckedModeBanner: false, home: UiGallery());
}

class UiGallery extends StatefulWidget {
  const UiGallery({super.key});

  @override
  State<UiGallery> createState() => _UiGalleryState();
}

class _UiGalleryState extends State<UiGallery> {
  bool _dark = Uri.base.queryParameters['dark'] == '1';

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('UI gallery'),
            actions: [
              AppIconButton(
                icon: _dark ? LucideIcons.sun : LucideIcons.moon,
                label: 'Switch theme',
                onPressed: () => setState(() => _dark = !_dark),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpace.l),
                children: _sections(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context) {
    const people = [
      (name: 'Dana K', seed: 'a', photoUrl: ''),
      (name: 'Marat R', seed: 'b', photoUrl: ''),
    ];
    final date = DateTime(2026, 12, 23, 19);
    Widget gap(String label) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: SectionLabel(label),
    );
    void nothing() {}

    return [
      gap('Buttons'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          AppButton(label: 'Primary', onPressed: nothing),
          AppButton(
            label: 'Soft',
            kind: AppButtonKind.soft,
            onPressed: nothing,
          ),
          AppButton(
            label: 'Outline',
            kind: AppButtonKind.outline,
            onPressed: nothing,
          ),
          AppButton(
            label: 'Ghost',
            kind: AppButtonKind.ghost,
            onPressed: nothing,
          ),
          AppButton(
            label: 'Leave',
            kind: AppButtonKind.danger,
            onPressed: nothing,
          ),
          AppButton(
            label: 'Join call',
            kind: AppButtonKind.live,
            icon: LucideIcons.video,
            onPressed: nothing,
          ),
          const AppButton(label: 'Disabled', onPressed: null),
          const AppButton(label: 'Loading', loading: true, onPressed: null),
          AppIconButton(
            icon: LucideIcons.bell,
            label: 'Notifications',
            dot: true,
            onPressed: nothing,
          ),
        ],
      ),
      gap('Fields'),
      const AppTextField(
        label: 'Work email',
        hint: 'you@company.kz',
        icon: LucideIcons.mail,
      ),
      const SizedBox(height: 12),
      const AppTextField(
        label: 'Password',
        icon: LucideIcons.lock,
        password: true,
      ),
      const SizedBox(height: 12),
      const AppTextField(
        label: 'Username',
        username: true,
        success: 'Available',
      ),
      const SizedBox(height: 12),
      const AppTextField(label: 'With error', error: 'Passwords do not match'),
      gap('Avatars, chips, tags'),
      const Wrap(
        spacing: 14,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppAvatar(name: 'Aigerim S', seed: '1', online: true),
          AppAvatar(name: 'Timur B', seed: '2'),
          AppAvatar(name: 'Madina R', seed: '3', badge: CountPill(2)),
          AppAvatar(name: 'Core Team', ink: true, size: 56),
          StackedAvatars(people: people, extra: 40),
          AppTag('flutter'),
          AppTag('firebase'),
          CountPill(15),
        ],
      ),
      const SizedBox(height: 8),
      const Wrap(
        spacing: 8,
        children: [
          AppChip(label: 'All', selected: true),
          AppChip(label: 'Unread · 4'),
          AppChip(label: 'Mobile', dot: Color(0xFF3D5AFE)),
          AppChip(label: 'AI', dot: Color(0xFF8B5CF6)),
        ],
      ),
      gap('Live'),
      LiveBanner(
        eyebrow: 'Event · DevOps · Google Meet',
        title: 'Kubernetes office hours: bring your broken cluster',
        meta: 'Hosted by Daniyar K. · started 18 min ago',
        people: people,
        extra: 39,
        action: 'Join call',
        onJoin: nothing,
      ),
      gap('Events'),
      EventCard(
        title: 'Flutter state management in 2027',
        category: 'Mobile',
        categoryColor: const Color(0xFF3D5AFE),
        platform: 'Zoom',
        startTime: date,
        meta: 'Wed 19:00 · Aigerim S. · 64 going',
        starred: true,
        onStar: nothing,
      ),
      const SizedBox(height: 10),
      EventCard(
        title: 'RAG in production: what broke',
        category: 'AI',
        categoryColor: const Color(0xFF8B5CF6),
        platform: 'Google Meet',
        startTime: date.add(const Duration(days: 5)),
        meta: 'Mon 18:00 · Amir M. · 112 going',
        onStar: nothing,
      ),
      gap('Channels and chats'),
      ChannelTile(
        name: 'flutter',
        description: 'Everything Flutter & Dart',
        members: 846,
        online: 32,
        joined: true,
        onToggle: nothing,
      ),
      const SizedBox(height: 10),
      ChannelTile(
        name: 'devops-cloud',
        description: 'K8s, CI/CD, cloud costs',
        members: 640,
        onToggle: nothing,
      ),
      const SizedBox(height: 10),
      const ChatListTile(
        name: 'Aigerim S.',
        seed: '1',
        message: "Sure, send me the PR and I'll review tonight",
        time: '10:52',
        unread: 2,
        online: true,
      ),
      const ChatListTile(
        name: 'InteChat core team',
        message: 'You: thanks, see you at the meetup!',
        time: 'Yesterday',
        group: true,
      ),
      gap('Messages'),
      ColoredBox(
        color: context.colors.surface,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              const DateChip('Today'),
              const MessageBubble(
                mine: false,
                sender: 'Timur B.',
                time: '10:42',
                text:
                    'Backoff with jitter, capped at 30 s:\n```\ndelay = min(30, 2^n)\n```',
                reactions: '+1 · 6',
              ),
              const MessageBubble(
                mine: true,
                text: "Nice, I'll copy that into our outbox.",
                time: '10:48',
                read: true,
              ),
              const MessageBubble(
                mine: false,
                quote: (author: 'You', text: 'Is 19:00 ok?'),
                text: "Perfect. I'll book a slot.",
                time: '10:49',
              ),
              MessageComposer(
                hint: 'Message #flutter',
                onSendText: (_) async {},
                onSendAttachment: (_) async {},
              ),
            ],
          ),
        ),
      ),
      gap('Cards, empty and progress'),
      const AppCard(
        child: Row(
          children: [
            SkillProgress(done: 5, total: 8),
            SizedBox(width: 14),
            Expanded(child: Text('Next: Intro to Firebase Functions')),
          ],
        ),
      ),
      const SizedBox(height: 10),
      const SkillProgress(done: 5, total: 8, ring: false),
      EmptyState(
        icon: LucideIcons.star,
        message: 'Star any event to add it here.',
        action: 'Browse events',
        onAction: nothing,
      ),
    ];
  }
}
