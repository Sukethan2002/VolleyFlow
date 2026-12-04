import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/backup_repository.dart';
import '../logic/live_match_session.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/glass_match_dialog.dart';
import '../widgets/gradient_background.dart';
import '../widgets/liquid_glass_panel.dart';
import '../theme/app_theme.dart';
import '../widgets/match_summary_widgets.dart';
import '../widgets/developer_contact.dart';
import '../widgets/offline_access_card.dart';
import 'how_to_use_screen.dart';

class BackupRestoreScreen extends StatefulWidget {
  final Future<Uint8List?> Function()? readBackupFile;
  const BackupRestoreScreen({super.key, this.readBackupFile});
  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final _repository = BackupRepository();
  bool _busy = false;
  String? _message;
  bool _failed = false;
  String _stage = 'backup operation';

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
      _failed = false;
    });
    try {
      await action();
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = error.message;
        });
      }
    } on StateError catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = error.message;
        });
      }
    } on MissingPluginException {
      if (mounted) {
        setState(() {
          _failed = true;
          _message =
              'File upload is not ready. Fully stop and restart the app, then try again.';
        });
      }
    } catch (error, stack) {
      debugPrint('VolleyFlow backup operation failed: $error\n$stack');
      if (mounted) {
        setState(() {
          _failed = true;
          _message = 'Could not complete $_stage.\n$error';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() => _run(() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: const Text('Download backup?'),
        content: const Text(
          'Save your teams, matches, tournaments and saved draft in a backup file. Keep it before uninstalling, then use Upload data to restore it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.file_download_rounded),
            label: const Text('Download'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _stage = 'downloading the backup';
    final backup = await _repository.capture();
    final stamp = backup.exportedAt
        .toLocal()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final saved = await FilePicker.saveFile(
      fileName: 'VolleyFlow-backup-$stamp.json',
      bytes: backup.encode(),
      mimeType: 'application/json',
      dialogTitle: 'Save VolleyFlow backup',
    );
    if (!mounted) return;
    setState(
      () => _message = saved == null
          ? 'Export cancelled.'
          : 'Backup exported. Keep a copy outside this app, for example in Downloads or your cloud drive.',
    );
  });

  Future<void> _restore() => _run(() async {
    _stage = 'opening the backup file';
    if (LiveMatchSession.score.value != null ||
        LiveMatchSession.tossOpen.value) {
      setState(
        () => _message =
            'Save your live match as a draft or finish it before restoring.',
      );
      return;
    }
    final Uint8List? bytes;
    if (widget.readBackupFile != null) {
      bytes = await widget.readBackupFile!();
    } else {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Choose VolleyFlow backup',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;
      _stage = 'reading the selected file';
      final length = await file.length();
      if (length != null && length > 10 * 1024 * 1024) {
        throw const FormatException('Choose a backup smaller than 10 MB.');
      }
      bytes = await file.readAsBytes();
    }
    if (bytes == null) return;
    _stage = 'validating the backup';
    final backup = BackupData.decode(bytes);
    if (!mounted) return;
    final mode = await showDialog<String>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: const Text('Upload backup'),
        subtitle:
            '${backup.teams.length} teams · ${backup.matches.length} matches · ${backup.tournaments.length} tournaments',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ImportOption(
              icon: Icons.merge_rounded,
              title: 'Merge data',
              description: 'Recommended · Keep your data and add new records.',
              color: AppTheme.primary,
              onTap: () => Navigator.pop(dialogContext, 'merge'),
            ),
            const SizedBox(height: 12),
            _ImportOption(
              icon: Icons.swap_horiz,
              title: 'Replace all data',
              description: 'Remove current data and use this backup.',
              color: const Color(0xFFFFA8AC),
              onTap: () => Navigator.pop(dialogContext, 'replace'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || mode == null) return;
    if (mode == 'merge') {
      await _mergeBackup(backup);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: const Text('Replace data with this backup?'),
        content: Text(
          '${backup.teams.length} teams\n'
          '${backup.matches.length} matches (including stopped matches)\n'
          '${backup.tournaments.length} tournaments\n'
          '${backup.draft == null ? 'No saved draft' : '1 saved draft'}\n\n'
          'Exported: ${backup.exportedAt.toLocal()}\n\n'
          'This replaces all teams, match history, tournaments, and the saved draft on this device. '
          'Export your current data first if you want to keep it.',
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
            child: const Text('Replace & restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (LiveMatchSession.score.value != null ||
        LiveMatchSession.tossOpen.value) {
      throw const FormatException(
        'A live match is open. Save it as a draft before restoring.',
      );
    }
    await _repository.restore(backup);
    if (mounted) {
      setState(
        () => _message =
            'Backup restored. Teams, history, draft, and rankings are ready.',
      );
    }
  });

  Future<void> _mergeBackup(BackupData backup) async {
    _stage = 'preparing the merge';
    final plan = await _repository.prepareMerge(backup);
    if (!mounted) return;
    final resolutions = <String, bool>{};
    for (final conflict in plan.conflicts) {
      final incoming = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: const Text('Match details differ'),
          subtitle: 'Same match ID. Choose one version to keep.',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Keep current version'),
                subtitle: Text(
                  '${conflict.existing.teamA} vs ${conflict.existing.teamB}\n'
                  '${matchResultLabel(conflict.existing)}\n'
                  '${matchDateLabel(conflict.existing.completedAt)}'
                  '${conflict.existing.isStopped ? '\nReason: ${conflict.existing.stopReason}' : ''}',
                ),
                onTap: () => Navigator.pop(dialogContext, false),
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Use uploaded version'),
                subtitle: Text(
                  '${conflict.incoming.teamA} vs ${conflict.incoming.teamB}\n'
                  '${matchResultLabel(conflict.incoming)}\n'
                  '${matchDateLabel(conflict.incoming.completedAt)}'
                  '${conflict.incoming.isStopped ? '\nReason: ${conflict.incoming.stopReason}' : ''}',
                ),
                onTap: () => Navigator.pop(dialogContext, true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel upload'),
            ),
          ],
        ),
      );
      if (!mounted || incoming == null) return;
      resolutions[conflict.existing.id] = incoming;
    }
    bool? useIncomingDraft;
    if (plan.hasDraftConflict) {
      String description(Map<String, dynamic> draft) =>
          '${draft['teamA']} vs ${draft['teamB']} · Set ${draft['set']}\n'
          '${draft['a']}–${draft['b']} points · Sets ${draft['aSets']}–${draft['bSets']}';
      useIncomingDraft = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: const Text('Choose your saved draft'),
          subtitle: 'Only one saved draft can be kept.',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Keep current draft'),
                subtitle: Text(description(plan.existingDraft!)),
                onTap: () => Navigator.pop(dialogContext, false),
              ),
              ListTile(
                title: const Text('Use uploaded draft'),
                subtitle: Text(description(plan.incomingDraft!)),
                onTap: () => Navigator.pop(dialogContext, true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel upload'),
            ),
          ],
        ),
      );
      if (!mounted || useIncomingDraft == null) return;
    }
    final resolved = plan.resolve(
      useIncomingMatches: resolutions,
      useIncomingDraft: useIncomingDraft,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: const Text('Merge this backup?'),
        content: Text(
          '${plan.addedTeams} new teams\n'
          '${plan.addedMatches} new matches\n'
          '${plan.addedTournaments} new tournaments\n'
          '${plan.keptTournaments} existing tournaments kept\n'
          '${plan.duplicateTeams} duplicate teams skipped\n'
          '${plan.duplicateMatches} duplicate matches skipped\n'
          '${plan.conflicts.length} match conflicts resolved\n'
          '${resolved.draft == null ? 'No saved draft' : '1 saved draft retained'}\n\n'
          'Existing records stay unless you chose an uploaded version. Existing tournament IDs keep their current draw and dates. Rankings will be recalculated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Merge data'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    if (LiveMatchSession.score.value != null ||
        LiveMatchSession.tossOpen.value) {
      throw const FormatException(
        'Save your active match before uploading data.',
      );
    }
    _stage = 'saving the merged data';
    await _repository.merge(
      plan,
      useIncomingMatches: resolutions,
      useIncomingDraft: useIncomingDraft,
    );
    if (mounted) {
      setState(
        () => _message =
            'Merged ${plan.addedTeams} teams, ${plan.addedMatches} matches and ${plan.addedTournaments} tournaments. Duplicate records were skipped.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBrandHeader(
          showSettings: false,
          onBack: () {
            if (!_busy) Navigator.of(context).maybePop();
          },
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: LayoutBuilder(
                builder: (context, viewport) => SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: viewport.maxHeight > 40
                          ? viewport.maxHeight - 40
                          : 0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Settings',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const OfflineAccessCard(),
                            const Text(
                              'Backup & Restore',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _BackupAction(
                              icon: Icons.file_download_rounded,
                              title: 'Download data',
                              description:
                                  'Before uninstalling, download a backup to keep your matches and tournaments. After reinstalling, use Upload data to restore them.',
                              onTap: _busy ? null : _export,
                            ),
                            const SizedBox(height: 14),
                            _BackupAction(
                              icon: Icons.file_upload_rounded,
                              title: 'Upload data',
                              description:
                                  'Upload a backup. Merge with your data or replace it.',
                              onTap: _busy ? null : _restore,
                            ),
                            if (LiveMatchSession.score.value != null ||
                                LiveMatchSession.tossOpen.value)
                              const Padding(
                                padding: EdgeInsets.only(top: 14),
                                child: Text(
                                  'Save your current match as a draft first to include it.',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            if (_busy)
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            if (_message != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Text(
                                  _message!,
                                  style: TextStyle(
                                    color: _failed
                                        ? const Color(0xFFFFA8AC)
                                        : AppTheme.secondary,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 24),
                            _BackupAction(
                              icon: Icons.menu_book_outlined,
                              title: 'How to use',
                              description:
                                  'A quick guide to matches, tournaments and backups.',
                              onTap: _busy
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const HowToUseScreen(),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 32, bottom: 8),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              children: [
                                DeveloperContact(),
                                SizedBox(height: 20),
                                Divider(
                                  color: Color(0x26FFFFFF),
                                  indent: 48,
                                  endIndent: 48,
                                  height: 1,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  '© 2026 VolleyFlow. All rights reserved.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Developed by Anthonipillai Sukethan',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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
}

class _ImportOption extends StatelessWidget {
  final IconData icon;
  final String title, description;
  final Color color;
  final VoidCallback onTap;
  const _ImportOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Material(
      color: color.withValues(alpha: 0.09),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Color(0xFFE1EAF8),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, color: color, size: 22),
            ],
          ),
        ),
      ),
    ),
  );
}

class _BackupAction extends StatelessWidget {
  final IconData icon;
  final String title, description;
  final VoidCallback? onTap;
  const _BackupAction({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return LiquidGlassPanel(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(
                      alpha: onTap == null ? 0.06 : 0.16,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 30,
                    color: onTap == null
                        ? AppTheme.textSecondary
                        : AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
