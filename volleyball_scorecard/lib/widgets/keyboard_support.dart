import 'dart:async';
import 'package:flutter/material.dart';

/// Rechecks the focused field after native keyboards finish changing the viewport.
class KeyboardSupport extends StatefulWidget {
  static const scrollPadding = EdgeInsets.fromLTRB(24, 24, 24, 80);
  final Widget child;
  const KeyboardSupport({super.key, required this.child});

  @override
  State<KeyboardSupport> createState() => _KeyboardSupportState();
}

class _KeyboardSupportState extends State<KeyboardSupport>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_reveal);
  }

  @override
  void didChangeMetrics() => _reveal();

  void _reveal() {
    _timer?.cancel();
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      _timer = Timer(const Duration(milliseconds: 350), () {
        if (!mounted || View.of(context).viewInsets.bottom == 0) return;
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null || !focused.mounted) return;
        Scrollable.ensureVisible(
          focused,
          alignment: 0.25,
          duration: const Duration(milliseconds: 180),
        );
      });
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_reveal);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
