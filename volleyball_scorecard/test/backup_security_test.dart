import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/data/backup_repository.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/models/team.dart';
import 'package:volleyball_scorecard/models/volleyball_match.dart';
import 'package:volleyball_scorecard/models/tournament.dart';

final class SilentDropStore extends InMemorySharedPreferencesAsync {
  SilentDropStore() : super.empty();
  String? dropKey;
  @override
  Future<bool> setStringList(
    String key,
    List<String> value,
    SharedPreferencesOptions options,
  ) async {
    if (key == dropKey) {
      dropKey = null;
      return false;
    }
    return super.setStringList(key, value, options);
  }
}

Map<String, dynamic> draft() => {
  'version': 1,
  'stage': 'toss',
  'id': 'draft',
  'teamA': 'Eagles',
  'teamB': 'Falcons',
  'bestOf': 3,
  'pointsPerSet': 25,
  'initialServer': 'Eagles',
  'initialLeft': true,
  'tossWinner': 'Eagles',
  'tossChoice': 'Serve',
  'a': 0,
  'b': 0,
  'set': 1,
  'aSets': 0,
  'bSets': 0,
  'server': 'Eagles',
  'firstServer': 'Eagles',
  'aStartsLeft': true,
  'events': [],
  'aTimeouts': [],
  'bTimeouts': [],
  'sets': [],
  'decidingTarget': null,
  'needsDecidingSetup': false,
  'decidingToss': null,
};

Uint8List file(Map<String, dynamic> value) =>
    Uint8List.fromList(utf8.encode(jsonEncode(value)));
Map<String, dynamic> envelope(Map<String, dynamic>? d) => {
  'app': 'VolleyFlow',
  'version': 1,
  'exportedAt': '2026-12-04T00:00:00.000',
  'teams': [],
  'matches': [],
  'tournaments': [],
  'draft': d,
};

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  final invalid = <String, void Function(Map<String, dynamic>)>{
    'null toss winner in toss setup': (d) => d['tossWinner'] = null,
    'unknown draft stage': (d) => d['stage'] = 'unexpected',
    'same team with different case': (d) => d['teamB'] = ' eAGLes ',
    'fabricated sets won': (d) => d['aSets'] = 99,
    'invalid toss choice': (d) => d['tossChoice'] = 'unexpected',
    'oversized time-out display': (d) => d['aTimeouts'] = ['x' * 1000],
    'invalid final toss choice': (d) => d['decidingToss'] = {
      'winner': 'Eagles',
      'server': 'Eagles',
      'left': true,
      'choice': 'unexpected',
    },
    'duplicate completed set numbers': (d) {
      d.addAll({
        'stage': 'live',
        'bestOf': 5,
        'set': 3,
        'aSets': 2,
        'sets': [
          for (var i = 0; i < 2; i++)
            {
              'setNumber': 1,
              'teamAScore': 25,
              'teamBScore': 10,
              'targetPoints': 25,
              'firstServer': 'Eagles',
              'teamAStartsLeft': true,
            },
        ],
      });
    },
  };
  for (final entry in invalid.entries) {
    test(
      'untrusted backup rejects ${entry.key} without changing local records',
      () async {
        await TeamRepository().ensureTeams(['Keep me']);
        final value = draft();
        entry.value(value);
        expect(
          () => BackupData.decode(file(envelope(value))),
          throwsFormatException,
        );
        await expectLater(
          BackupRepository().restore(BackupData([], [], value, DateTime.now())),
          throwsFormatException,
        );
        expect((await TeamRepository().getAll()).single.name, 'Keep me');
      },
    );
  }
  test('oversized and malformed binary backups are rejected', () {
    expect(
      () => BackupData.decode(Uint8List(10 * 1024 * 1024 + 1)),
      throwsFormatException,
    );
    expect(
      () => BackupData.decode(Uint8List.fromList([0xFF, 0xFE, 0x00])),
      throwsFormatException,
    );
  });
  for (final key in ['saved_teams', 'completed_matches']) {
    test(
      'restore detects silently dropped $key writes and recovers prior data',
      () async {
        final store = SilentDropStore();
        SharedPreferencesAsyncPlatform.instance = store;
        await TeamRepository().ensureTeams(['Keep me']);
        store.dropKey = key;
        final backup = BackupData(
          [
            Team(id: 'a', name: 'Eagles', createdAt: DateTime.now()),
            Team(id: 'b', name: 'Falcons', createdAt: DateTime.now()),
          ],
          [
            VolleyballMatch(
              id: 'incoming',
              teamA: 'Eagles',
              teamB: 'Falcons',
              bestOf: 3,
              pointsPerSet: 25,
              completedAt: DateTime.now(),
              winner: '',
              sets: [],
              status: 'stopped',
              stopReason: 'Rain',
            ),
          ],
          null,
          DateTime.now(),
        );
        await expectLater(BackupRepository().restore(backup), throwsStateError);
        expect((await TeamRepository().getAll()).single.name, 'Keep me');
        expect(await MatchRepository().getAll(), isEmpty);
      },
    );
  }
  test(
    'tournament metadata rejects unknown fixtures and oversized identifiers',
    () {
      final tournament = Tournament(
        id: 't',
        name: 'Cup',
        createdAt: DateTime.now(),
        randomDraw: false,
        slots: [const TournamentSlot('a'), const TournamentSlot('b')],
        dates: {'r9m99': DateTime(2026)},
      );
      expect(tournament.validate, throwsFormatException);
      expect(
        () => tournament
            .copyWith(
              dates: {},
              slots: [TournamentSlot('x' * 201), const TournamentSlot('b')],
            )
            .validate(),
        throwsFormatException,
      );
    },
  );
}
