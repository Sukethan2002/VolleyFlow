import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'rotation_court.dart';

/// Lives in the Scaffold body, so the header, footer and keyboard are excluded
/// from its drag area. Fractions preserve a safe position when the screen changes.
class MovableRotationOverlay extends StatefulWidget {
  final Widget child;
  final bool visible;
  final VoidCallback? onPressed;
  const MovableRotationOverlay({
    super.key,
    required this.child,
    required this.visible,
    required this.onPressed,
  });

  @override
  State<MovableRotationOverlay> createState() => _MovableRotationOverlayState();
}

class _MovableRotationOverlayState extends State<MovableRotationOverlay> {
  static const _storageKey = 'rotation_button_position_v1';
  static const _diameter = 56.0;
  final _preferences = SharedPreferencesAsync();
  Offset _fraction = const Offset(1, 1);
  Offset? _dragOffset;
  bool _touched = false;
  Future<void> _saving = Future.value();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await _preferences.getString(_storageKey);
      if (raw == null) return;
      final position = jsonDecode(raw) as Map<String, dynamic>;
      final x = (position['x'] as num).toDouble();
      final y = (position['y'] as num).toDouble();
      if (!x.isFinite || !y.isFinite || x < 0 || x > 1 || y < 0 || y > 1) {
        return;
      }
      if (mounted && !_touched) setState(() => _fraction = Offset(x, y));
    } catch (_) {
      // Missing/corrupt/unavailable preferences never prevent live scoring.
    }
  }

  void _save() {
    final encoded = jsonEncode({'x': _fraction.dx, 'y': _fraction.dy});
    _saving = _saving.then((_) async {
      try {
        await _preferences.setString(_storageKey, encoded);
      } catch (_) {
        // The button remains movable if this optional preference cannot save.
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) return widget.child;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth, height = constraints.maxHeight;
          if (width < _diameter || height < _diameter) return widget.child;
          final marginX = math.min(16.0, (width - _diameter) / 2);
          final marginY = math.min(16.0, (height - _diameter) / 2);
          final rangeX = math.max(0.0, width - _diameter - 2 * marginX);
          final rangeY = math.max(0.0, height - _diameter - 2 * marginY);
          Offset bound(Offset point) => Offset(
            point.dx.clamp(marginX, marginX + rangeX),
            point.dy.clamp(marginY, marginY + rangeY),
          );
          final normal = Offset(
            marginX + rangeX * _fraction.dx,
            marginY + rangeY * _fraction.dy,
          );
          final position = bound(_dragOffset ?? normal);
          void endDrag() {
            if (_dragOffset == null) return;
            final end = bound(_dragOffset!);
            setState(() {
              _fraction = Offset(
                rangeX == 0 ? 0.5 : (end.dx - marginX) / rangeX,
                rangeY == 0 ? 0.5 : (end.dy - marginY) / rangeY,
              );
              _dragOffset = null;
            });
            _save();
          }

          return Stack(
            children: [
              Positioned.fill(child: widget.child),
              Positioned(
                left: position.dx,
                top: position.dy,
                width: _diameter,
                height: _diameter,
                child: Semantics(
                  hint: 'Drag to move. Tap to open rotation.',
                  child: GestureDetector(
                    key: const ValueKey('movable-rotation-button'),
                    dragStartBehavior: DragStartBehavior.down,
                    onPanStart: (_) {
                      _touched = true;
                      setState(() => _dragOffset = position);
                    },
                    onPanUpdate: (details) => setState(
                      () => _dragOffset = bound(
                        (_dragOffset ?? position) + details.delta,
                      ),
                    ),
                    onPanEnd: (_) => endDrag(),
                    onPanCancel: endDrag,
                    child: FloatingActionButton(
                      heroTag: 'match-rotation',
                      tooltip: 'Rotation',
                      onPressed: widget.onPressed,
                      shape: const CircleBorder(),
                      backgroundColor: AppTheme.primary,
                      child: const ExcludeSemantics(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RotationCourtIcon(),
                            SizedBox(height: 3),
                            Text(
                              'Rotation',
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
