import 'dart:ui';
import 'package:flutter/material.dart';

/// Shared surface for every app dialog and modal sheet.
class FrostedPopupSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const FrostedPopupSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFBAC8D5).withValues(alpha: 0.27),
                const Color(0xFF507B8B).withValues(alpha: 0.22),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: child,
        ),
      ),
    );
  }
}
