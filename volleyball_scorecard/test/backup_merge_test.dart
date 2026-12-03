import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/data/backup_repository.dart';
import 'package:volleyball_scorecard/data/backup_merge.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/models/team.dart';
import 'package:volleyball_scorecard/models/set_score.dart';
import 'package:volleyball_scorecard/models/volleyball_match.dart';
import 'package:volleyball_scorecard/logic/team_standings.dart';

final date = DateTime(2026, 12, 3);
Team team(String id, String name) => Team(id: id, name: name, createdAt: date);
VolleyballMatch match(
  String id,
  String a,
  String b, {
  int opponentScore = 15,
}) => VolleyballMatch(
  id: id,
  teamA: a,
  teamB: b,
  bestOf: 3,
  pointsPerSet: 25,
  completedAt: date,
  winner: a,
  sets: [
    for (var i = 1; i <= 2; i++)
      SetScore(
        setNumber: i,
        teamAScore: 25,
        teamBScore: opponentScore,
        targetPoints: 25,
        firstServer: a,
        teamAStartsLeft: true,
      ),
  ],
);
Map<String, dynamic> draft(String id, int a) => {
  'version': 1,
  'id': id,
  'teamA': 'Eagles',
  'teamB': 'Falcons',
  'initialServer': 'Eagles',
  'initialLeft': true,
  'bestOf': 3,
  'pointsPerSet': 25,
  'tossWinner': 'Eagles',
  'tossChoice': 'Serve',
  'a': a,
  'b': 0,
  'set': 1,
  'aSets': 0,
  'bSets': 0,
  'server': 'Eagles',
  'firstServer': 'Eagles',
  'aStartsLeft': true,
  'events': List.filled(a, 'Eagles'),
  'aTimeouts': [],
  'bTimeouts': [],
  'sets': [],
  'decidingTarget': null,
  'needsDecidingSetup': false,
  'decidingToss': null,
};

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  test(
    'merge canonicalizes names and IDs, skips duplicates and is repeatable',
    () async {
      final repo = BackupRepository();
      await TeamRepository().ensureTeams(['Eagles', 'Falcons']);
      await MatchRepository().save(match('same', 'Eagles', 'Falcons'));
      final before = await repo.capture();
      final uploaded = BackupData(
        [
          team('another-eagles-id', ' eAGLes '),
          // Reused team ID with a different name must receive a unique ID.
          team(before.teams.first.id, 'Tigers'),
          team('falcons-id', 'Falcons'),
        ],
        [
          match('same', ' eAGLes ', 'Falcons'),
          match('new-game', ' eAGLes ', 'Tigers'),
        ],
        null,
        date,
      );
      final plan = await repo.prepareMerge(uploaded);
      expect(plan.addedTeams, 1);
      expect(plan.duplicateTeams, 2);
      expect(plan.addedMatches, 1);
      expect(plan.duplicateMatches, 1);
      expect(plan.conflicts, isEmpty);
      await repo.merge(plan);
      var saved = await repo.capture();
      expect(saved.teams.length, 3);
      expect(saved.teams.map((t) => t.id).toSet().length, 3);
      expect(saved.matches.length, 2);
      expect(
        saved.matches.every((m) => m.teamA == 'Eagles' && m.winner == 'Eagles'),
        isTrue,
      );
      expect(calculateStandings(saved.teams, saved.matches).first.wins, 2);
      await repo.merge(await repo.prepareMerge(uploaded));
      saved = await repo.capture();
      expect(saved.teams.length, 3);
      expect(saved.matches.length, 2);
      expect(calculateStandings(saved.teams, saved.matches).first.wins, 2);
    },
  );
  test(
    'match conflicts require an explicit version choice and never duplicate',
    () async {
      final repo = BackupRepository();
      await TeamRepository().ensureTeams(['Eagles', 'Falcons']);
      await MatchRepository().save(match('same', 'Eagles', 'Falcons'));
      final current = await repo.capture();
      final upload = BackupData(
        current.teams,
        [match('same', 'Eagles', 'Falcons', opponentScore: 20)],
        null,
        date,
      );
      var plan = await repo.prepareMerge(upload);
      expect(plan.conflicts.length, 1);
      expect(() => plan.resolve(), throwsStateError);
      expect(
        (await MatchRepository().getAll()).single.sets.first.teamBScore,
        15,
      );
      await repo.merge(plan, useIncomingMatches: {'same': false});
      expect(
        (await MatchRepository().getAll()).single.sets.first.teamBScore,
        15,
      );
      plan = await repo.prepareMerge(upload);
      await repo.merge(plan, useIncomingMatches: {'same': true});
      final matches = await MatchRepository().getAll();
      expect(matches.length, 1);
      expect(matches.single.sets.first.teamBScore, 20);
    },
  );
  test(
    'draft conflict needs a choice; completed matches cannot be revived as drafts',
    () {
      final teams = [team('a', 'Eagles'), team('b', 'Falcons')];
      var plan = BackupMergePlan.create(
        BackupData(teams, [], draft('one', 1), date),
        BackupData(teams, [], draft('two', 2), date),
      );
      expect(plan.hasDraftConflict, isTrue);
      expect(() => plan.resolve(), throwsStateError);
      expect(plan.resolve(useIncomingDraft: false).draft!['id'], 'one');
      expect(plan.resolve(useIncomingDraft: true).draft!['id'], 'two');
      plan = BackupMergePlan.create(
        BackupData(teams, [match('one', 'Eagles', 'Falcons')], null, date),
        BackupData(teams, [], draft('one', 1), date),
      );
      expect(plan.resolve().draft, isNull);
    },
  );
  test('stale merge preview cannot overwrite newer local records', () async {
    final repo = BackupRepository();
    await TeamRepository().ensureTeams(['Eagles']);
    final plan = await repo.prepareMerge(
      BackupData([team('b', 'Falcons')], [], null, date),
    );
    await TeamRepository().ensureTeams(['Tigers']);
    await expectLater(repo.merge(plan), throwsStateError);
    expect(
      (await TeamRepository().getAll()).map((t) => t.name),
      contains('Tigers'),
    );
  });
}
