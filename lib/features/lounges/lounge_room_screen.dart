import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../presence/user_avatar.dart';
import '../../core/users/user_cache.dart';
import 'lounge_service.dart';

/// Inside a lounge: who is here, who is speaking, mute and leave.
class LoungeRoomScreen extends StatefulWidget {
  final Lounge lounge;

  const LoungeRoomScreen({super.key, required this.lounge});

  @override
  State<LoungeRoomScreen> createState() => _LoungeRoomScreenState();
}

class _LoungeRoomScreenState extends State<LoungeRoomScreen> {
  final _room = Room();
  String? _error;
  bool _connected = false;
  bool _micOn = true;

  @override
  void initState() {
    super.initState();
    _room.addListener(_changed);
    _connect();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _connect() async {
    try {
      final access = await LiveKitApi.join(widget.lounge.id);
      await _room.connect(access.url, access.token);
      await _room.localParticipant?.setMicrophoneEnabled(true);
      if (mounted) setState(() => _connected = true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = '$e'.replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _toggleMic() async {
    final next = !_micOn;
    setState(() => _micOn = next);
    try {
      await _room.localParticipant?.setMicrophoneEnabled(next);
    } catch (e) {
      if (mounted) setState(() => _micOn = !next);
    }
  }

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    await _room.disconnect();
    navigator.pop();
  }

  @override
  void dispose() {
    _room.removeListener(_changed);
    _room.disconnect();
    _room.dispose();
    super.dispose();
  }

  List<Participant> get _people => [
    if (_room.localParticipant != null) _room.localParticipant!,
    ..._room.remoteParticipants.values,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.lounge.title, style: text.titleMedium),
            if (widget.lounge.topic.isNotEmpty)
              Text(widget.lounge.topic, style: text.bodySmall),
          ],
        ),
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    AppButton(
                      label: context.tr('Try again'),
                      onPressed: () {
                        setState(() => _error = null);
                        _connect();
                      },
                    ),
                  ],
                ),
              ),
            )
          : !_connected
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: GridView.extent(
                    maxCrossAxisExtent: 160,
                    padding: const EdgeInsets.all(20),
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                    children: [
                      for (final person in _people) _tile(context, person),
                    ],
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIconButton(
                          icon: _micOn ? LucideIcons.mic : LucideIcons.micOff,
                          label: _micOn ? 'Mute' : 'Unmute',
                          onPressed: _toggleMic,
                        ),
                        const SizedBox(width: 16),
                        AppButton(
                          label: context.tr('Leave'),
                          kind: AppButtonKind.danger,
                          icon: LucideIcons.logOut,
                          onPressed: _leave,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _tile(BuildContext context, Participant person) {
    final c = context.colors;
    final speaking = person.isSpeaking;
    return UserBuilder(
      userId: person.identity,
      builder: (context, data) {
        final name = data?['name'] as String? ?? '…';
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: speaking ? c.success : Colors.transparent,
                  width: 3,
                ),
              ),
              child: UserAvatar(
                userId: person.identity,
                name: name,
                photoUrl: data?['photoUrl'] as String? ?? '',
                size: 72,
                presence: false,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.body(13.5, weight: FontWeight.w600),
            ),
            if (person.isMuted)
              Icon(LucideIcons.micOff, size: 14, color: c.textMuted),
          ],
        );
      },
    );
  }
}
