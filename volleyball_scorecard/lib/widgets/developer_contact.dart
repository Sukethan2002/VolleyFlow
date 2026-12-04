import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class DeveloperContact extends StatefulWidget {
  static const email = 'anthonipillaisukethan@gmail.com';
  final Future<bool> Function(Uri)? openEmail;
  const DeveloperContact({super.key, this.openEmail});
  @override
  State<DeveloperContact> createState() => _DeveloperContactState();
}

class _DeveloperContactState extends State<DeveloperContact> {
  bool _opening = false;
  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _email() async {
    if (_opening) return;
    _opening = true;
    try {
      final uri = Uri(scheme: 'mailto', path: DeveloperContact.email);
      final opened = await (widget.openEmail ?? (uri) => launchUrl(uri))(uri);
      if (!opened) {
        _message(
          'Could not open an email app. Long-press the email address to copy it.',
        );
      }
    } catch (_) {
      _message(
        'Could not open an email app. Long-press the email address to copy it.',
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(
        const ClipboardData(text: DeveloperContact.email),
      );
      _message('Email address copied.');
    } catch (_) {
      _message('Could not copy the address. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 410),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Need help?',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Tooltip(
            message: 'Email the developer',
            child: TextButton(
              onPressed: _email,
              onLongPress: _copy,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.mail_outline_rounded, size: 16),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      DeveloperContact.email,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
