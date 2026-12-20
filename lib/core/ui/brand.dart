import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tokens.dart';
import 'type.dart';

/// The "ic" mark: white letters on a primary rounded square.
class IcMark extends StatelessWidget {
  final double size;

  const IcMark({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'InteChat',
      image: true,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.primary,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Text(
          'ic',
          textScaler: TextScaler.noScaling,
          style: AppType.heading(
            size * 0.42,
            height: 1,
          ).copyWith(color: AppColors.onFill),
        ),
      ),
    );
  }
}

/// The multicolored Google "G" for the sign-in button.
class GoogleLogo extends StatelessWidget {
  final double size;

  const GoogleLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _GooglePainter()),
  );
}

class _GooglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.width - stroke) / 2,
    );
    double rad(double degrees) => degrees * math.pi / 180;
    void arc(Color color, double from, double sweep) => canvas.drawArc(
      rect,
      rad(from),
      rad(sweep),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    arc(const Color(0xFFEA4335), -135, 90); // top
    arc(const Color(0xFFFBBC05), 135, 90); // left
    arc(const Color(0xFF34A853), 45, 90); // bottom
    arc(const Color(0xFF4285F4), 0, 45); // right
    // The crossbar of the G.
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5,
        size.height * 0.5 - stroke / 2,
        size.width * 0.5,
        stroke,
      ),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Decorative shapes of the hero: a tilted primary square, an orange circle
/// and a dark pill. They sit at the edges and never behind text.
class HeroShapes extends StatelessWidget {
  const HeroShapes({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final unit = math.min(box.maxWidth, box.maxHeight);
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: -unit * 0.12,
                top: -unit * 0.06,
                child: Transform.rotate(
                  angle: 0.26,
                  child: Container(
                    width: unit * 0.5,
                    height: unit * 0.5,
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(unit * 0.14),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: unit * 0.08,
                bottom: unit * 0.2,
                child: Container(
                  width: unit * 0.15,
                  height: unit * 0.15,
                  decoration: BoxDecoration(
                    color: c.live,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: -unit * 0.05,
                bottom: unit * 0.06,
                child: Container(
                  width: unit * 0.24,
                  height: unit * 0.09,
                  decoration: BoxDecoration(
                    color: c.ink2,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
