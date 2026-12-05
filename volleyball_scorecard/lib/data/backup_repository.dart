import 'dart:convert';
import 'dart:typed_data';

import '../models/team.dart';
import '../models/volleyball_match.dart';
import '../models/set_score.dart';
import '../models/set_rotation.dart';
import 'team_repository.dart';
import 'match_repository.dart';
import 'match_draft_repository.dart';
import 'backup_merge.dart';
import '../models/tournament.dart';
import 'tournament_repository.dart';

class BackupData {
  final List<Team> teams;
  final List<VolleyballMatch> matches;
  final Map<String, dynamic>? draft;
  final DateTime exportedAt;
  final List<Tournament> tournaments;
  const BackupData(
    this.teams,
    this.matches,
    this.draft,
    this.exportedAt, {
    this.tournaments = const [],
  });

  Map<String, dynamic> toJson() => {
    'app': 'VolleyFlow',
    'version': 1,
    'exportedAt': exportedAt.toIso8601String(),
    'teams': teams.map((team) => team.toJson()).toList(),
    'matches': matches.map((match) => match.toJson()).toList(),
    'draft': draft,
    'tournaments': tournaments.map((t) => t.toJson()).toList(),
  };

  Uint8List encode() => Uint8List.fromList(
    utf8.encode(const JsonEncoder.withIndent('  ').convert(toJson())),
  );

  static BackupData decode(Uint8List bytes) {
    try {
      if (bytes.length > 10 * 1024 * 1024) {
        throw const FormatException('Backup exceeds the 10 MB limit.');
      }
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      if (json['app'] != 'VolleyFlow' || json['version'] != 1) {
        throw const FormatException(
          'Choose a supported VolleyFlow backup (version 1).',
        );
      }
      final teams = (json['teams'] as List)
          .map((t) => Team.fromJson(t as Map<String, dynamic>))
          .toList();
      final matches = (json['matches'] as List)
          .map((m) => VolleyballMatch.fromJson(m as Map<String, dynamic>))
          .toList();
      final draft = json['draft'] as Map<String, dynamic>?;
      final date = DateTime.parse(json['exportedAt'] as String);
      final tournaments = (json['tournaments'] as List? ?? [])
          .map((t) => Tournament.fromJson(Map<String, dynamic>.from(t as Map)))
          .toList();
      _unique(tournaments.map((t) => t.id));
      _unique(teams.map((t) => t.id));
      _unique(teams.map((t) => TeamRepository.normalize(t.name)));
      _unique(matches.map((m) => m.id));
      for (final t in teams) {
        _name(t.name);
      }
      for (final m in matches) {
        _name(m.teamA);
        _name(m.teamB);
        if (TeamRepository.normalize(m.teamA) ==
                TeamRepository.normalize(m.teamB) ||
            ![3, 5].contains(m.bestOf) ||
            ![10, 15, 20, 25].contains(m.pointsPerSet) ||
            !['stopped', 'completed'].contains(m.status) ||
            m.sets.length > m.bestOf ||
            m.sets.map((s) => s.setNumber).toSet().length != m.sets.length) {
          throw const FormatException('Invalid match rules or teams.');
        }
        for (var i = 0; i < m.sets.length; i++) {
          final set = m.sets[i];
          if (set.setNumber != i + 1) {
            throw const FormatException('Invalid set order.');
          }
          _set(set, m.teamA, m.teamB);
          if ((set.teamAScore - set.teamBScore).abs() < 2 ||
              (set.teamAScore > set.teamBScore
                      ? set.teamAScore
                      : set.teamBScore) <
                  set.targetPoints) {
            throw const FormatException(
              'A completed set has an invalid final score.',
            );
          }
        }
        if (m.unfinishedSet != null) {
          _set(m.unfinishedSet!, m.teamA, m.teamB);
        }
        if (m.isStopped) {
          if (m.stopReason == null ||
              m.stopReason!.trim().isEmpty ||
              m.stopReason!.length > 300 ||
              m.winner.isNotEmpty) {
            throw const FormatException('Invalid stopped-match reason.');
          }
        } else if (![m.teamA, m.teamB].contains(m.winner)) {
          throw const FormatException('Invalid match winner.');
        } else {
          final aWon = m.teamASetsWon > m.teamBSetsWon;
          if ((aWon ? m.teamASetsWon : m.teamBSetsWon) != m.bestOf ~/ 2 + 1 ||
              m.winner != (aWon ? m.teamA : m.teamB) ||
              m.unfinishedSet != null) {
            throw const FormatException(
              'Match result does not match its set scores.',
            );
          }
        }
        for (final toss in m.tosses) {
          if (![m.teamA, m.teamB].contains(toss.winner) ||
              ![m.teamA, m.teamB].contains(toss.firstServer) ||
              !['Serve', 'Receive', 'Court side'].contains(toss.choice)) {
            throw const FormatException('Invalid toss details.');
          }
        }
      }
      if (draft != null) _draft(draft);
      return BackupData(teams, matches, draft, date, tournaments: tournaments);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException(
        'The file is incomplete or is not a valid VolleyFlow backup.',
      );
    }
  }

  static void _name(String name) {
    if (name.trim().isEmpty || name.length > 200) {
      throw const FormatException('Invalid team name.');
    }
  }

  static void _unique(Iterable<String> values) {
    final list = values.toList();
    if (list.any((v) => v.trim().isEmpty || v.length > 200) ||
        list.toSet().length != list.length) {
      throw const FormatException(
        'Backup contains missing or duplicate identifiers.',
      );
    }
  }

  static void _set(SetScore s, String a, String b) {
    if (s.setNumber < 1 ||
        s.setNumber > 5 ||
        s.teamAScore < 0 ||
        s.teamBScore < 0 ||
        ![10, 15, 20, 25].contains(s.targetPoints) ||
        ![a, b].contains(s.firstServer) ||
        (s.courtSwitchPoint != null &&
            (s.courtSwitchPoint! < 1 ||
                s.courtSwitchPoint! > s.targetPoints))) {
      throw const FormatException('Invalid set score or time-out count.');
    }
    _timeouts(s.teamATimeouts);
    _timeouts(s.teamBTimeouts);
    s.rotation?.validateAgainst(s.teamAScore, s.teamBScore, s.firstServer == a);
  }

  static void _timeouts(List<String> values) {
    if (values.length > 2 ||
        values.any((v) => v.trim().isEmpty || v.length > 64)) {
      throw const FormatException('Invalid time-out records.');
    }
  }

  static void _draft(Map<String, dynamic> d) {
    _name(d['teamA'] as String);
    _name(d['teamB'] as String);
    if (d['version'] != 1 ||
        (d['id'] as String).trim().isEmpty ||
        (d['id'] as String).length > 200 ||
        (d['stage'] != null && !['toss', 'live'].contains(d['stage'])) ||
        ![3, 5].contains(d['bestOf']) ||
        ![10, 15, 20, 25].contains(d['pointsPerSet']) ||
        TeamRepository.normalize(d['teamA'] as String) ==
            TeamRepository.normalize(d['teamB'] as String)) {
      throw const FormatException('Invalid draft rules.');
    }
    for (final key in ['a', 'b', 'aSets', 'bSets']) {
      if (d[key] is! int || (d[key] as int) < 0) {
        throw const FormatException('Invalid draft scores.');
      }
    }
    if (d['set'] is! int ||
        (d['set'] as int) < 1 ||
        (d['set'] as int) > (d['bestOf'] as int)) {
      throw const FormatException('Invalid draft set.');
    }
    for (final key in ['initialLeft', 'aStartsLeft', 'needsDecidingSetup']) {
      if (d[key] is! bool) throw const FormatException('Invalid draft sides.');
    }
    for (final key in ['initialServer', 'server', 'firstServer']) {
      if (![d['teamA'], d['teamB']].contains(d[key])) {
        throw const FormatException('Invalid draft server.');
      }
    }
    if (!['Serve', 'Receive', 'Court side'].contains(d['tossChoice']) ||
        (d['decidingTarget'] != null &&
            ![10, 15, 20, 25].contains(d['decidingTarget']))) {
      throw const FormatException('Invalid draft target.');
    }
    if ((d['stage'] == 'toss' && d['tossWinner'] == null) ||
        (d['tossWinner'] != null &&
            ![d['teamA'], d['teamB']].contains(d['tossWinner']))) {
      throw const FormatException('Invalid draft toss winner.');
    }
    final events = List<String>.from(d['events'] as List);
    final rotationEnabled = d['rotationEnabled'] ?? false;
    final rotationNeedsSetup = d['rotationNeedsSetup'] ?? false;
    final rotationChoicePending = d['rotationChoicePending'] ?? false;
    if (rotationEnabled is! bool ||
        rotationChoicePending is! bool ||
        (rotationChoicePending &&
            (rotationEnabled || d['a'] != 0 || d['b'] != 0 || d['set'] != 1)) ||
        rotationNeedsSetup is! bool ||
        (!rotationEnabled && (rotationNeedsSetup || d['rotation'] != null))) {
      throw const FormatException('Invalid rotation preference.');
    }
    if (rotationEnabled) {
      if (rotationNeedsSetup) {
        if (d['rotation'] != null || d['a'] != 0 || d['b'] != 0) {
          throw const FormatException(
            'A new lineup cannot contain scored points.',
          );
        }
      } else {
        if (d['rotation'] == null) {
          throw const FormatException('Missing rotation lineup.');
        }
        final rotation = SetRotation.fromJson(
          Map<String, dynamic>.from(d['rotation'] as Map),
        );
        rotation.validateAgainst(
          d['a'] as int,
          d['b'] as int,
          d['firstServer'] == d['teamA'],
          points: events.map((t) => t == d['teamA']).toList(),
        );
        if (rotation.view.servingA != (d['server'] == d['teamA'])) {
          throw const FormatException(
            'Rotation server does not match the scoreboard.',
          );
        }
      }
    }
    if (events.any((t) => ![d['teamA'], d['teamB']].contains(t)) ||
        events.where((t) => t == d['teamA']).length != d['a'] ||
        events.where((t) => t == d['teamB']).length != d['b']) {
      throw const FormatException('Draft point history does not match scores.');
    }
    for (final key in ['aTimeouts', 'bTimeouts']) {
      _timeouts(List<String>.from(d[key] as List));
    }
    final sets = (d['sets'] as List)
        .map((s) => SetScore.fromJson(s as Map<String, dynamic>))
        .toList();
    if (sets.length != (d['set'] as int) - 1 ||
        sets.length >= (d['bestOf'] as int)) {
      throw const FormatException('Draft set progress is inconsistent.');
    }
    var aWon = 0, bWon = 0;
    for (var i = 0; i < sets.length; i++) {
      final set = sets[i];
      _set(set, d['teamA'] as String, d['teamB'] as String);
      if (set.setNumber != i + 1 ||
          (set.teamAScore - set.teamBScore).abs() < 2 ||
          (set.teamAScore > set.teamBScore ? set.teamAScore : set.teamBScore) <
              set.targetPoints) {
        throw const FormatException('Invalid completed set in draft.');
      }
      if (set.teamAScore > set.teamBScore) {
        aWon++;
      } else {
        bWon++;
      }
    }
    if (d['aSets'] != aWon ||
        d['bSets'] != bWon ||
        aWon >= (d['bestOf'] as int) ~/ 2 + 1 ||
        bWon >= (d['bestOf'] as int) ~/ 2 + 1) {
      throw const FormatException('Draft sets won do not match its results.');
    }
    if (d['stage'] == 'toss' &&
        (d['set'] != 1 ||
            d['a'] != 0 ||
            d['b'] != 0 ||
            (d['aTimeouts'] as List).isNotEmpty ||
            (d['bTimeouts'] as List).isNotEmpty)) {
      throw const FormatException('Opening toss cannot contain match scores.');
    }
    if (d['decidingToss'] != null) {
      final toss = d['decidingToss'] as Map<String, dynamic>;
      if (![d['teamA'], d['teamB']].contains(toss['winner']) ||
          ![d['teamA'], d['teamB']].contains(toss['server']) ||
          !['Serve', 'Receive', 'Court side'].contains(toss['choice']) ||
          toss['left'] is! bool) {
        throw const FormatException('Invalid draft toss.');
      }
    }
  }
}

class BackupRepository {
  Future<BackupMergePlan> prepareMerge(BackupData backup) async =>
      BackupMergePlan.create(await capture(), backup);

  Future<void> merge(
    BackupMergePlan plan, {
    Map<String, bool> useIncomingMatches = const {},
    bool? useIncomingDraft,
  }) async {
    if (!plan.matchesCurrent(await capture())) {
      throw StateError('Local data changed. Please upload the backup again.');
    }
    await restore(
      plan.resolve(
        useIncomingMatches: useIncomingMatches,
        useIncomingDraft: useIncomingDraft,
      ),
    );
  }

  Future<BackupData> capture() async => BackupData(
    await TeamRepository().getAll(),
    await MatchRepository().getAll(),
    await MatchDraftRepository().load(),
    DateTime.now(),
    tournaments: await TournamentRepository().getAll(),
  );

  Future<void> restore(BackupData backup) async {
    // Validate again at the storage boundary before any write.
    final validated = BackupData.decode(backup.encode());
    final previous = await capture();
    try {
      await _write(validated);
    } catch (_) {
      try {
        await _write(previous);
      } catch (_) {
        throw StateError(
          'Restore and recovery failed. Keep your backup file and retry restoration.',
        );
      }
      throw StateError('Restore failed. Previous data was restored.');
    }
    MatchRepository.changes.value++;
  }

  Future<void> _write(BackupData backup) async {
    await TeamRepository().saveAll(backup.teams);
    await MatchRepository().replaceAll(backup.matches, notify: false);
    await TournamentRepository().replaceAll(backup.tournaments);
    if (backup.draft == null) {
      await MatchDraftRepository().clear();
    } else {
      await MatchDraftRepository().save(backup.draft!);
    }
  }
}
