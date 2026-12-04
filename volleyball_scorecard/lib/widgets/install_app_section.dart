import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../logic/app_download_status.dart';
import '../platform/app_install.dart';
import '../theme/app_theme.dart';
import 'liquid_glass_panel.dart';

class InstallAppSection extends StatefulWidget {
  final Future<bool> Function()? download;
  final bool showHeading;
  const InstallAppSection({super.key, this.download, this.showHeading = true});

  @override
  State<InstallAppSection> createState() => _InstallAppSectionState();
}

class _InstallAppSectionState extends State<InstallAppSection> {
  bool _downloading = false;
  bool _failed = false, _iphoneHelp = false;
  String? _message;

  Future<void> _download() async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _failed = false;
      _message = 'Preparing your Android download…';
    });
    try {
      final started = await (widget.download ?? downloadAndroidApp)();
      if (started && kIsWeb) await AppDownloadStatus.recordDownloadStarted();
      if (!mounted) return;
      setState(() {
        _failed = !started;
        _message = started
            ? 'Download started.\n1. Open Downloads and tap VolleyFlow.apk.\n2. If Android asks, allow installation from this browser.\n3. Tap Install, then Open.'
            : 'The APK is not available on this website yet. Try again after the website is updated.';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = 'Could not download. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Widget _card({required Widget child, required VoidCallback? onTap}) =>
      LiquidGlassPanel(
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (widget.showHeading) ...[
        const Text(
          'Install app',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
      ],
      _card(
        onTap: _downloading ? null : _download,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.android, color: Color(0xFF9EEBB6), size: 30),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Android',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text('Download the APK and open it to install.'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _downloading ? null : _download,
                icon: const Icon(Icons.file_download_rounded),
                label: Text(
                  _downloading
                      ? 'Preparing download…'
                      : 'Download Android APK · v1.0.0',
                ),
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                style: TextStyle(
                  color: _failed ? const Color(0xFFFFA8AC) : AppTheme.primary,
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      _card(
        onTap: () => setState(() => _iphoneHelp = !_iphoneHelp),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.apple, color: Colors.white, size: 30),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'iPhone',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              '1. Open this website in Safari.\n2. Tap Share, then Add to Home Screen. If missing, scroll down to Edit Actions to add it.\n3. Keep Open as Web App on, if shown, then tap Add.',
            ),
            TextButton.icon(
              onPressed: () => setState(() => _iphoneHelp = !_iphoneHelp),
              icon: Icon(
                _iphoneHelp ? Icons.expand_less : Icons.info_outline,
                size: 18,
              ),
              label: Text(_iphoneHelp ? 'Hide extra help' : 'More iPhone help'),
            ),
            if (_iphoneHelp)
              const Text(
                'Scroll the Share menu to find Add to Home Screen. Then launch VolleyFlow from its new Home Screen icon while online once.',
                style: TextStyle(color: AppTheme.primary),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      const Text(
        'Download or load once while online. Use data backup to move your matches to the Android app.',
        style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
      ),
    ],
  );
}
