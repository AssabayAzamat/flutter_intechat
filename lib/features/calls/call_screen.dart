import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import '../../core/users/user_cache.dart';
import '../lounges/lounge_service.dart';
import 'call_service.dart';

/// The picture to show for [person]: a shared screen first, then the camera.
VideoTrack? videoOf(Participant person) {
  VideoTrack? camera;
  for (final publication in person.videoTrackPublications) {
    final track = publication.track;
    if (track is! VideoTrack || publication.muted) continue;
    if (publication.source == TrackSource.screenShareVideo) return track;
    camera ??= track;
  }
  return camera;
}

/// A call in progress, from either end.
class CallScreen extends StatefulWidget {
  final String callId;
  final String otherUserId;
  final bool video;

  const CallScreen({
    super.key,
    required this.callId,
    required this.otherUserId,
    required this.video,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final _service = CallService();
  final _room = Room();
  late final EventsListener<RoomEvent> _events = _room.createListener();
  StreamSubscription<Call>? _call;
  String? _error;
  bool _connected = false;
  bool _micOn = true;
  late bool _cameraOn = widget.video;
  bool _sharing = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _events.listen((_) {
      if (mounted) setState(() {});
    });
    // The other side hanging up or declining closes this screen too.
    _call = _service.watch(widget.callId).listen((call) {
      if (call.status == CallStatus.ended ||
          call.status == CallStatus.declined) {
        _close();
      }
    });
    _connect();
  }

  Future<void> _connect() async {
    try {
      final access = await LiveKitApi.join(widget.callId);
      await _room.connect(access.url, access.token);
      await _room.localParticipant?.setMicrophoneEnabled(true);
      if (_cameraOn) await _room.localParticipant?.setCameraEnabled(true);
      if (mounted) setState(() => _connected = true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = '$e'.replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _toggle(
    bool current,
    Future<Object?> Function(bool) apply,
    void Function(bool) set,
  ) async {
    set(!current);
    setState(() {});
    try {
      await apply(!current);
    } catch (_) {
      set(current);
      if (mounted) setState(() {});
    }
  }

  Future<void> _close() async {
    if (_leaving || !mounted) return;
    _leaving = true;
    final navigator = Navigator.of(context);
    await _room.disconnect();
    if (navigator.mounted) navigator.pop();
  }

  Future<void> _hangUp() async {
    try {
      await _service.end(widget.callId);
    } catch (_) {
      // The room is left either way.
    }
    await _close();
  }

  @override
  void dispose() {
    _call?.cancel();
    _events.dispose();
    _room.disconnect();
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remote = _room.remoteParticipants.values.firstOrNull;
    final remoteVideo = remote == null ? null : videoOf(remote);
    final local = _room.localParticipant;
    final localVideo = local == null ? null : videoOf(local);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, style: const TextStyle(color: Colors.white)),
                    const SizedBox(height: 12),
                    AppButton(
                      label: context.tr('Leave'),
                      kind: AppButtonKind.danger,
                      onPressed: _hangUp,
                    ),
                  ],
                ),
              )
            : Stack(
                children: [
                  Positioned.fill(
                    child: remoteVideo != null
                        ? VideoTrackRenderer(remoteVideo)
                        : _waiting(context, remote != null),
                  ),
                  if (localVideo != null)
                    Positioned(
                      right: 16,
                      top: 16,
                      width: 110,
                      height: 150,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        child: VideoTrackRenderer(localVideo),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 24,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIconButton(
                          icon: _micOn ? LucideIcons.mic : LucideIcons.micOff,
                          label: _micOn ? 'Mute' : 'Unmute',
                          onPressed: !_connected
                              ? null
                              : () => _toggle(
                                  _micOn,
                                  (on) => _room.localParticipant!
                                      .setMicrophoneEnabled(on),
                                  (v) => _micOn = v,
                                ),
                        ),
                        const SizedBox(width: 14),
                        AppIconButton(
                          icon: _cameraOn
                              ? LucideIcons.video
                              : LucideIcons.videoOff,
                          label: _cameraOn ? 'Camera off' : 'Camera on',
                          onPressed: !_connected
                              ? null
                              : () => _toggle(
                                  _cameraOn,
                                  (on) => _room.localParticipant!
                                      .setCameraEnabled(on),
                                  (v) => _cameraOn = v,
                                ),
                        ),
                        const SizedBox(width: 14),
                        AppIconButton(
                          icon: LucideIcons.screenShare,
                          label: _sharing ? 'Stop sharing' : 'Share screen',
                          onPressed: !_connected
                              ? null
                              : () => _toggle(
                                  _sharing,
                                  (on) => _room.localParticipant!
                                      .setScreenShareEnabled(on),
                                  (v) => _sharing = v,
                                ),
                        ),
                        const SizedBox(width: 14),
                        AppButton(
                          label: context.tr('Leave'),
                          kind: AppButtonKind.danger,
                          icon: LucideIcons.phoneOff,
                          onPressed: _hangUp,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _waiting(BuildContext context, bool joined) {
    return UserBuilder(
      userId: widget.otherUserId,
      builder: (context, data) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              data?['name'] as String? ?? '…',
              style: AppType.heading(24).copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              joined
                  ? context.tr('Connected')
                  : context.tr(_connected ? 'Calling…' : 'Connecting…'),
              style: AppType.body(15).copyWith(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

/// Starts a call to [otherUserId] and opens the call screen.
Future<void> placeCall(
  BuildContext context, {
  required String otherUserId,
  required bool video,
}) async {
  final me = FirebaseAuth.instance.currentUser!.uid;
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final id = await CallService().start(
      callerId: me,
      calleeId: otherUserId,
      video: video,
    );
    await navigator.push(
      MaterialPageRoute(
        builder: (_) =>
            CallScreen(callId: id, otherUserId: otherUserId, video: video),
      ),
    );
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Could not call: $e')));
  }
}
