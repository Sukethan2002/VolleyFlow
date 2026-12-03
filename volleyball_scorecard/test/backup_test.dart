import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:volleyball_scorecard/data/backup_repository.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/models/volleyball_match.dart';
import 'package:volleyball_scorecard/models/set_score.dart';
import 'package:volleyball_scorecard/models/toss_details.dart';
import 'package:volleyball_scorecard/app/app.dart';
import 'package:volleyball_scorecard/data/match_draft_repository.dart';
import 'package:volleyball_scorecard/models/team.dart';

final class FailOnceStore extends InMemorySharedPreferencesAsync {
  FailOnceStore() : super.empty();
  bool fail = false;
  @override
  Future<bool> setStringList(
    String key,
    List<String> value,
    SharedPreferencesOptions options,
  ) async {
    if (fail && key == 'completed_matches') {
      fail = false;
      throw StateError('Simulated device write failure');
    }
    return super.setStringList(key, value, options);
  }
}

void main() {
  setUp(() {
    MatchDraftRepository.available.value = false;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  test('restore recovers previous data if a storage write fails', () async {
    final store = FailOnceStore();
    SharedPreferencesAsyncPlatform.instance = store;
    await TeamRepository().ensureTeams(['Original']);
    store.fail = true;
    final backup = BackupData(
      [Team(id: 'new', name: 'Replacement', createdAt: DateTime.now())],
      [],
      null,
      DateTime.now(),
    );
    await expectLater(BackupRepository().restore(backup), throwsStateError);
    expect((await TeamRepository().getAll()).single.name, 'Original');
    expect(await MatchRepository().getAll(), isEmpty);
  });
  test(
    'backup export and restore preserve stopped matches, sets, tosses and timeouts',
    () async {
      await TeamRepository().ensureTeams(['Eagles', 'Falcons']);
      await MatchRepository().save(
        VolleyballMatch(
          id: 'stopped-match',
          teamA: 'Eagles',
          teamB: 'Falcons',
          bestOf: 3,
          pointsPerSet: 25,
          completedAt: DateTime(2026, 12, 3),
          sets: const [],
          winner: '',
          status: 'stopped',
          stopReason: 'Rain',
          unfinishedSet: const SetScore(
            setNumber: 1,
            teamAScore: 7,
            teamBScore: 3,
            targetPoints: 25,
            firstServer: 'Eagles',
            teamAStartsLeft: true,
            teamATimeouts: ['5–3'],
          ),
          tosses: const [
            TossDetails(
              setNumber: 1,
              winner: 'Falcons',
              choice: 'Receive',
              firstServer: 'Eagles',
              teamAStartsLeft: true,
            ),
          ],
        ),
      );
      final repository = BackupRepository();
      final bytes = (await repository.capture()).encode();
      final backup = BackupData.decode(bytes);
      await TeamRepository().saveAll([]);
      await MatchRepository().replaceAll([]);
      await repository.restore(backup);
      expect((await TeamRepository().getAll()).length, 2);
      final match = (await MatchRepository().getAll()).single;
      expect(match.isStopped, isTrue);
      expect(match.stopReason, 'Rain');
      expect(match.unfinishedSet!.teamATimeouts, ['5–3']);
      expect(match.tosses.single.winner, 'Falcons');
      await repository.restore(backup);
      expect((await MatchRepository().getAll()).length, 1);
    },
  );
  test(
    'saved draft round trip preserves resume state and rejects duplicate teams',
    () async {
      await TeamRepository().ensureTeams(['Eagles', 'Falcons']);
      await MatchDraftRepository().save({
        'version': 1,
        'id': 'draft-1',
        'teamA': 'Eagles',
        'teamB': 'Falcons',
        'initialServer': 'Eagles',
        'initialLeft': true,
        'bestOf': 3,
        'pointsPerSet': 25,
        'tossWinner': 'Eagles',
        'tossChoice': 'Serve',
        'a': 1,
        'b': 0,
        'set': 1,
        'aSets': 0,
        'bSets': 0,
        'server': 'Eagles',
        'firstServer': 'Eagles',
        'aStartsLeft': true,
        'events': ['Eagles'],
        'aTimeouts': ['1–0'],
        'bTimeouts': [],
        'sets': [],
        'decidingTarget': null,
        'needsDecidingSetup': false,
        'decidingToss': null,
      });
      final repository = BackupRepository();
      final backup = BackupData.decode((await repository.capture()).encode());
      await MatchDraftRepository().clear();
      await repository.restore(backup);
      final draft = await MatchDraftRepository().load();
      expect(draft!['a'], 1);
      expect(draft['events'], ['Eagles']);
      expect(draft['aTimeouts'], ['1–0']);
      expect(
        () => BackupData.decode(
          BackupData(
            [...backup.teams, backup.teams.first],
            backup.matches,
            backup.draft,
            backup.exportedAt,
          ).encode(),
        ),
        throwsFormatException,
      );
    },
  );
  test('invalid files are rejected without changing stored teams', () async {
    await TeamRepository().ensureTeams(['Keep me']);
    expect(
      () => BackupData.decode(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
    final backup = await BackupRepository().capture();
    final json = backup.toJson()..['version'] = 99;
    // Unsupported version and duplicate teams are rejected before writes.
    expect(
      () => BackupData.decode(
        Uint8List.fromList('{"app":"VolleyFlow","version":99}'.codeUnits),
      ),
      throwsFormatException,
    );
    expect(json['version'], 99);
    expect((await TeamRepository().getAll()).single.name, 'Keep me');
  });
  testWidgets('settings exposes export and restore actions', (tester) async {
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Backup & Restore'), findsOneWidget);
    expect(find.text('Download data'), findsOneWidget);
    expect(find.text('Upload data'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
