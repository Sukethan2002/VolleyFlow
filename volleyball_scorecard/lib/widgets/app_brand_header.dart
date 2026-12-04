import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../theme/app_theme.dart';
import '../logic/live_match_session.dart';
import 'liquid_glass_panel.dart';
import '../screens/backup_restore_screen.dart';
import 'web_download_shortcut.dart';

class AppBrandHeader extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onBack;
  final bool showLiveBanner;
  final bool showSettings;

  const AppBrandHeader({
    super.key,
    this.onBack,
    this.showLiveBanner = true,
    this.showSettings = true,
  });

  @override
  Size get preferredSize => Size.fromHeight(
    !showLiveBanner || LiveMatchSession.score.value == null ? 72 : 148,
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1D40).withValues(alpha: 0.8),
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              ),
            ),
            child: Row(
              children: [
                if (onBack != null) ...[
                  IconButton(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back),
                    color: AppTheme.textPrimary,
                    tooltip: 'Back',
                  ),
                  const SizedBox(width: 4),
                ],
                const VolleyballMark(size: 44),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VolleyFlow',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      Text(
                        'OFFLINE SCORECARD',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showSettings && kIsWeb) const WebDownloadShortcut(),
                if (showSettings)
                  IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(
                      Icons.settings_outlined,
                      color: AppTheme.textPrimary,
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const BackupRestoreScreen(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ValueListenableBuilder<LiveScore?>(
            valueListenable: LiveMatchSession.score,
            builder: (context, score, _) {
              if (!showLiveBanner || score == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: LiquidGlassPanel(
                  borderRadius: 16,
                  padding: EdgeInsets.zero,
                  child: InkWell(
                    onTap:
                        LiveMatchSession.resumeToss ?? LiveMatchSession.resume,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.sports_volleyball,
                            size: 20,
                            color: AppTheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${score.teamA} ${score.a} — ${score.b} ${score.teamB}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'LIVE · Set ${score.set} · Sets ${score.aSets}–${score.bSets} · Tap to score',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.primary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class VolleyballMark extends StatelessWidget {
  final double size;

  const VolleyballMark({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.23),
      child: Image.asset(
        'assets/branding/volleyflow-logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel:
            'VolleyFlow volleyball, champion crown and scorecard logo',
        errorBuilder: (context, error, stackTrace) => SizedBox.square(
          dimension: size,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFF07142E)),
            child: Icon(Icons.sports_volleyball, color: Color(0xFFFFD541)),
          ),
        ),
      ),
    );
  }
}
