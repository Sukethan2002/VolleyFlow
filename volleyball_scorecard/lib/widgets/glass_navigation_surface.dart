import 'dart:ui';
import 'package:flutter/material.dart';

Path _dockPath(Size size) {
  const top = 22.0;
  final radius = (size.height - top) / 2;
  final center = size.width / 2;
  return Path()
    ..moveTo(radius, top)
    ..lineTo(center - 54, top)
    ..cubicTo(center - 39, top, center - 36, 1, center, 1)
    ..cubicTo(center + 36, 1, center + 39, top, center + 54, top)
    ..lineTo(size.width - radius, top)
    ..arcToPoint(
      Offset(size.width - radius, size.height),
      radius: Radius.circular(radius),
    )
    ..lineTo(radius, size.height)
    ..arcToPoint(Offset(radius, top), radius: Radius.circular(radius))
    ..close();
}

class GlassNavigationSurface extends StatelessWidget {
  const GlassNavigationSurface({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _DockShadow(),
      foregroundPainter: _DockBorder(),
      child: ClipPath(
        clipper: _DockClipper(),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF476484).withValues(alpha: 0.34),
                  const Color(0xFF142D4C).withValues(alpha: 0.42),
                  const Color(0xFF22647A).withValues(alpha: 0.32),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DockClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _dockPath(size);
  @override
  bool shouldReclip(covariant _DockClipper oldClipper) => false;
}

class _DockShadow extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas.drawShadow(
    _dockPath(size),
    Colors.black.withValues(alpha: 0.35),
    10,
    false,
  );
  @override
  bool shouldRepaint(covariant _DockShadow oldDelegate) => false;
}

class _DockBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7DA6BF), Color(0xFF385570), Color(0xFF5E9EAD)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(_dockPath(size), paint);
  }

  @override
  bool shouldRepaint(covariant _DockBorder oldDelegate) => false;
}
