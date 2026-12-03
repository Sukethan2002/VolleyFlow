import 'package:flutter/material.dart';

class UndoPointButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool compact;
  final String? tooltip;
  const UndoPointButton({
    super.key,
    required this.onPressed,
    this.compact = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(compact ? 14 : 18);
    final button = Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: enabled
                ? const [Color(0xFFFFA8AC), Color(0xFFEF6676)]
                : const [Color(0xFF653440), Color(0xFF452934)],
          ),
          border: Border.all(
            color: const Color(
              0xFFFFE7EA,
            ).withValues(alpha: enabled ? 0.7 : 0.15),
          ),
        ),
        child: TextButton.icon(
          onPressed: onPressed,
          icon: Icon(compact ? Icons.close : Icons.undo_rounded),
          label: compact
              ? const SizedBox.shrink()
              : const Text('Undo last point'),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF541326),
            disabledForegroundColor: const Color(0xFFC299A3),
            minimumSize: Size(compact ? 44 : 0, compact ? 44 : 54),
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 18),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(borderRadius: radius),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
