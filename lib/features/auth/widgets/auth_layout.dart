import 'package:flutter/material.dart';

import '../../../core/ui/brand.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/events.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';

/// Width from which sign-in becomes a split screen.
const kAuthSplitWidth = 1024.0;

/// Frame of every sign-in screen. On a phone the form scrolls under an
/// optional [hero]; on a wide screen a dark brand panel sits on the left and
/// the form is centered on the right.
class AuthLayout extends StatelessWidget {
  final Widget form;

  /// Dark block above the form on phones (login only).
  final Widget? hero;

  /// Replaces the app bar of phone screens without a hero.
  final PreferredSizeWidget? appBar;
  final double formWidth;

  const AuthLayout({
    super.key,
    required this.form,
    this.hero,
    this.appBar,
    this.formWidth = 400,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= kAuthSplitWidth) {
          return Scaffold(
            backgroundColor: c.surface,
            body: Row(
              children: [
                const Expanded(child: _BrandPanel()),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: formWidth),
                        child: form,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: c.surface,
          appBar: hero == null ? appBar : null,
          body: SafeArea(
            top: hero == null,
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ?hero,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                        child: form,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Phone hero of the sign-in screen.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      // At least 300 high; taller when large text needs the room.
      constraints: const BoxConstraints(minHeight: 300),
      color: c.ink,
      child: Stack(
        children: [
          const Positioned.fill(child: HeroShapes()),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 252),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const IcMark(size: 52),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 32),
                        // The shapes live on the right; the text keeps left.
                        FractionallySizedBox(
                          widthFactor: 0.72,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Your IT community, in one place.',
                            style: AppType.heading(
                              28,
                              height: 1.15,
                            ).copyWith(color: AppColors.onInk),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Chat, learn and meet people who build.',
                          style: AppType.body(
                            14.5,
                          ).copyWith(color: AppColors.onInkMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      color: c.ink,
      child: Stack(
        children: [
          const Positioned.fill(child: HeroShapes()),
          // A short window or large text scrolls instead of overflowing.
          // The logo stays on top and the text at the bottom of a tall window;
          // a short one scrolls.
          LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.all(56),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 112),
                child: _content(c),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(AppColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const IcMark(size: 44),
            const SizedBox(width: 12),
            Text(
              'InteChat',
              style: AppType.heading(22).copyWith(color: AppColors.onInk),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 40),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Text(
                "Where Kazakhstan's developers talk, learn and meet.",
                style: AppType.heading(
                  48,
                  height: 1.1,
                ).copyWith(color: AppColors.onInk),
              ),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Text(
                'Channels for your stack, live events and a person to ask '
                'when you are stuck.',
                style: AppType.body(
                  16,
                  height: 1.5,
                ).copyWith(color: AppColors.onInkMuted),
              ),
            ),
            const SizedBox(height: 32),
            // An example of what a live event looks like; not real data.
            Semantics(
              label: 'Example of a live event',
              excludeSemantics: true,
              child: Container(
                width: 360,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.callTile,
                  borderRadius: BorderRadius.circular(AppRadius.block),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LiveBadge(),
                    const SizedBox(height: 10),
                    Text(
                      'Kubernetes office hours',
                      style: AppType.heading(
                        17,
                      ).copyWith(color: AppColors.onInk),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'DevOps · Google Meet',
                      style: AppType.body(
                        13,
                      ).copyWith(color: AppColors.onInkMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ],
    );
  }
}

/// "or" between two ways of signing in.
class OrDivider extends StatelessWidget {
  final String label;

  const OrDivider({super.key, this.label = 'or'});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(child: Divider(color: c.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            label,
            style: AppType.body(13.5).copyWith(color: c.textMuted),
          ),
        ),
        Expanded(child: Divider(color: c.border)),
      ],
    );
  }
}

/// "New to InteChat? Create an account".
class AuthSwitch extends StatelessWidget {
  final String prompt;
  final String action;
  final VoidCallback onTap;

  const AuthSwitch({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prompt, style: AppType.body(14.5).copyWith(color: c.textMuted)),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    );
  }
}

/// A banner for errors that do not belong to one field.
class InlineNotice extends StatelessWidget {
  final String message;

  const InlineNotice(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      color: c.liveSoft,
      borderColor: c.liveSoft,
      padding: const EdgeInsets.all(12),
      child: Text(
        message,
        style: AppType.body(14).copyWith(color: c.dangerText),
      ),
    );
  }
}
