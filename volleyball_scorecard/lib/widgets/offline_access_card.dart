import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../platform/offline_access.dart';
import '../theme/app_theme.dart';
import 'liquid_glass_panel.dart';

class OfflineAccessCard extends StatefulWidget {
  const OfflineAccessCard({super.key});

  @override
  State<OfflineAccessCard> createState() => _OfflineAccessCardState();
}

class _OfflineAccessCardState extends State<OfflineAccessCard> {
  void Function()? _unwatch;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _unwatch = watchOfflineAccess(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _unwatch?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();
    final status = offlineAccessStatus();
    final ready = status == 'ready';
    final preparing = status == 'preparing';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LiquidGlassPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ready
                      ? Icons.offline_pin_outlined
                      : Icons.cloud_download_outlined,
                  color: ready ? AppTheme.secondary : AppTheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ready
                        ? 'Ready offline'
                        : preparing
                        ? 'Preparing offline access…'
                        : 'Offline setup incomplete',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              ready
                  ? 'App files are saved on this device. You can reopen without internet.'
                  : preparing
                  ? 'Stay online until this says Ready offline. Open your Home Screen app online once too.'
                  : 'Connect to the internet and retry before using the app offline.',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            if (preparing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ] else if (!ready) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: retryOfflineAccess,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry offline setup'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
