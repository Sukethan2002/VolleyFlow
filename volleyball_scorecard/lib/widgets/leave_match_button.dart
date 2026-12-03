import 'package:flutter/material.dart';
import 'glass_match_dialog.dart';

class LeaveMatchButton extends StatefulWidget {
  final Future<void> Function()? onDiscard;
  const LeaveMatchButton({super.key, required this.onDiscard});
  @override
  State<LeaveMatchButton> createState() => _LeaveMatchButtonState();
}

class _LeaveMatchButtonState extends State<LeaveMatchButton> {
  bool _busy = false;
  Future<void> _leave() async {
    if (_busy || widget.onDiscard == null) return;
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: const Text('Discard & start new match?'),
          content: const Text(
            'This clears the current setup or unfinished match and its saved draft. '
            'It will not be saved in Past Matches or affect rankings. '
            'Completed match history and saved teams stay unchanged.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB62C49),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Discard & start new'),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) await widget.onDiscard!();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not leave. Your match is still open. Please retry.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: OutlinedButton.icon(
      onPressed: _busy || widget.onDiscard == null ? null : _leave,
      icon: const Icon(Icons.logout_rounded, size: 18),
      label: const Text('Leave'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFFFA8AC),
        side: const BorderSide(color: Color(0x667F354B)),
      ),
    ),
  );
}
