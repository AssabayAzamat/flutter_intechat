import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/fields.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../notifications/notifications_screen.dart' show ago;
import 'lounge_room_screen.dart';
import 'lounge_service.dart';

/// Voice lounges to join, and a way to open one.
class LoungesScreen extends StatefulWidget {
  const LoungesScreen({super.key});

  @override
  State<LoungesScreen> createState() => _LoungesScreenState();
}

class _LoungesScreenState extends State<LoungesScreen> {
  final _service = LoungeService();
  late final _lounges = _service.lounges();
  final _me = FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<void> _open() async {
    final title = TextEditingController();
    final topic = TextEditingController();
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.of(sheet).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('New lounge'),
              style: Theme.of(sheet).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            AppTextField(label: 'Title', controller: title),
            const SizedBox(height: 12),
            AppTextField(label: 'Topic (optional)', controller: topic),
            const SizedBox(height: 16),
            AppButton(
              label: context.tr('Create'),
              expand: true,
              onPressed: () => Navigator.pop(sheet, true),
            ),
          ],
        ),
      ),
    );
    final name = title.text, about = topic.text;
    title.dispose();
    topic.dispose();
    if (created != true || name.trim().isEmpty) return;
    try {
      await _service.create(hostId: _me, title: name, topic: about);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          context.tr('Lounges'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _open,
        icon: const Icon(LucideIcons.mic),
        label: Text(context.tr('New lounge')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: StreamBuilder<List<Lounge>>(
            stream: _lounges,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return EmptyState(
                  icon: LucideIcons.circleAlert,
                  message: 'Could not load lounges: ${snapshot.error}',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final lounges = snapshot.data!;
              if (lounges.isEmpty) {
                return const EmptyState(
                  icon: LucideIcons.mic,
                  message: 'No lounges yet. Open the first one.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: lounges.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final lounge = lounges[i];
                  return AppCard(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LoungeRoomScreen(lounge: lounge),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.audioLines, color: c.link),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lounge.title,
                                style: AppType.body(
                                  15,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                [
                                  if (lounge.topic.isNotEmpty) lounge.topic,
                                  ago(lounge.createdAt, DateTime.now()),
                                ].join(' · '),
                                style: AppType.body(
                                  13,
                                ).copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        if (lounge.hostId == _me)
                          IconButton(
                            tooltip: context.tr('Close'),
                            icon: const Icon(LucideIcons.x),
                            onPressed: () => _service.close(lounge.id),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
