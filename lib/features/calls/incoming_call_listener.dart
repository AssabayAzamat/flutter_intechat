import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/feature_flags.dart';
import '../../core/l10n.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/tokens.dart';
import '../../core/users/user_cache.dart';
import '../lounges/lounge_service.dart';
import 'call_screen.dart';
import 'call_service.dart';

/// Shows a banner over [child] while someone is calling the signed-in user.
class IncomingCallListener extends StatefulWidget {
  final Widget child;

  const IncomingCallListener({super.key, required this.child});

  @override
  State<IncomingCallListener> createState() => _IncomingCallListenerState();
}

class _IncomingCallListenerState extends State<IncomingCallListener> {
  final _service = CallService();
  StreamSubscription<List<Call>>? _sub;
  Timer? _expire;
  Call? _call;
  OverlayEntry? _banner;

  @override
  void initState() {
    super.initState();
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (!kEnableInAppCalls || me == null) return;
    // Calls need the server's LiveKit keys; without them nothing rings.
    LiveKitApi.isConfigured().then((ok) {
      if (!ok || !mounted) return;
      _sub = _service.incoming(me).listen(_onCalls);
    });
  }

  void _onCalls(List<Call> calls) {
    final now = DateTime.now();
    final ringing = calls.where((c) => c.isRinging(now)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _expire?.cancel();
    final call = ringing.firstOrNull;
    if (call != null) {
      _expire = Timer(
        ringTime - now.difference(call.createdAt),
        () => _onCalls(calls),
      );
    }
    if (!mounted) return;
    _call = call;
    _sync();
  }

  /// The banner sits in the root overlay, so it shows over any open screen.
  void _sync() {
    _banner?.remove();
    _banner = null;
    final call = _call;
    if (call == null) return;
    _banner = OverlayEntry(builder: (context) => _bannerFor(context, call));
    Overlay.of(context, rootOverlay: true).insert(_banner!);
  }

  Future<void> _accept(Call call) async {
    final navigator = Navigator.of(context);
    _call = null;
    _sync();
    await _service.accept(call.id);
    await navigator.push(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          callId: call.id,
          otherUserId: call.callerId,
          video: call.video,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _expire?.cancel();
    _banner?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;

  Widget _bannerFor(BuildContext context, Call call) {
    final c = context.colors;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Material(
                elevation: 6,
                color: c.ink,
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: UserBuilder(
                    userId: call.callerId,
                    builder: (context, data) => Row(
                      children: [
                        Icon(
                          call.video ? LucideIcons.video : LucideIcons.phone,
                          color: AppColors.onInk,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${data?['name'] ?? '…'} ${context.tr('is calling')}',
                            style: const TextStyle(color: AppColors.onInk),
                          ),
                        ),
                        AppButton(
                          label: context.tr('Decline'),
                          kind: AppButtonKind.danger,
                          onPressed: () {
                            _call = null;
                            _sync();
                            _service.decline(call.id);
                          },
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: context.tr('Accept'),
                          onPressed: () => _accept(call),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
