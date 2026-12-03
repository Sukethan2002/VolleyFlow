import 'package:flutter/material.dart';
import '../logic/app_download_status.dart';
import '../platform/app_install.dart';
import '../theme/app_theme.dart';
import 'frosted_popup_surface.dart';
import 'install_app_section.dart';

// AppBrandHeader includes this widget only in web builds.
class WebDownloadShortcut extends StatefulWidget {
  const WebDownloadShortcut({super.key});
  @override
  State<WebDownloadShortcut> createState() => _WebDownloadShortcutState();
}

class _WebDownloadShortcutState extends State<WebDownloadShortcut> {
  bool _installed = false;
  late final void Function() _stopWatching;
  @override
  void initState() {
    super.initState();
    _installed = isInstalledWebApp();
    _stopWatching = watchAppInstallation(() {
      if (mounted) setState(() => _installed = isInstalledWebApp());
    });
    AppDownloadStatus.load();
  }

  @override
  void dispose() {
    _stopWatching();
    super.dispose();
  }

  void _open() {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close download options',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, _, _) => SafeArea(
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 76, 12, 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Material(
                color: Colors.transparent,
                child: FrostedPopupSurface(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Download VolleyFlow',
                                style: TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close download options',
                              onPressed: () => Navigator.pop(dialogContext),
                              icon: const Icon(
                                Icons.close,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const InstallAppSection(showHeading: false),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool?>(
    valueListenable: AppDownloadStatus.requested,
    builder: (context, requested, _) => requested != false || _installed
        ? const SizedBox.shrink()
        : Tooltip(
            message: 'Install app',
            child: OutlinedButton.icon(
              onPressed: _open,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Install'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                side: BorderSide(
                  color: AppTheme.primary.withValues(alpha: 0.45),
                ),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 40),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
  );
}
