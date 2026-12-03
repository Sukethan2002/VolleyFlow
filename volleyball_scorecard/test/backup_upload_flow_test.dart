import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/data/backup_repository.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/logic/live_match_session.dart';
import 'package:volleyball_scorecard/models/team.dart';
import 'package:volleyball_scorecard/screens/backup_restore_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    LiveMatchSession.score.value = null;
    LiveMatchSession.tossOpen.value = false;
  });
  testWidgets('upload file shows merge choice and completes confirmed merge', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await TeamRepository().ensureTeams(['Eagles']);
    final bytes = BackupData(
      [
        Team(id: 'duplicate', name: 'eagles', createdAt: DateTime(2026, 12, 3)),
        Team(id: 'new', name: 'Falcons', createdAt: DateTime(2026, 12, 3)),
      ],
      [],
      null,
      DateTime(2026, 12, 3),
    ).encode();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BackupRestoreScreen(readBackupFile: () async => bytes),
      ),
    );
    await tester.tap(find.text('Upload data'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Upload backup'), findsOneWidget);
    expect(find.text('Replace all data'), findsOneWidget);
    await tester.tap(find.text('Merge data'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Merge this backup?'), findsOneWidget);
    expect(find.textContaining('1 new teams'), findsOneWidget);
    await tester.tap(find.text('Merge data'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Merged 1 teams'), findsOneWidget);
    expect((await TeamRepository().getAll()).length, 2);
    expect(await MatchRepository().getAll(), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
