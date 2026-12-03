import 'dart:convert';
import '../models/team.dart';
import '../models/volleyball_match.dart';
import 'backup_repository.dart';
import 'team_repository.dart';
import '../models/tournament.dart';

String _stable(dynamic value) {
  dynamic sorted(dynamic v) {
    if (v is Map) {
      final keys = v.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: sorted(v[key])};
    }
    if (v is List) return v.map(sorted).toList();
    return v;
  }

  return jsonEncode(sorted(value));
}

class MatchImportConflict {
  final VolleyballMatch existing, incoming;
  const MatchImportConflict(this.existing, this.incoming);
}

class BackupMergePlan {
  final BackupData current;
  final List<Team> teams;
  final List<VolleyballMatch> matches;
  final List<MatchImportConflict> conflicts;
  final Map<String, dynamic>? existingDraft, incomingDraft;
  final int addedTeams, addedMatches, duplicateTeams, duplicateMatches;
  final List<Tournament> tournaments;
  final int addedTournaments, keptTournaments;
  const BackupMergePlan._(
    this.current,
    this.teams,
    this.matches,
    this.conflicts,
    this.existingDraft,
    this.incomingDraft,
    this.addedTeams,
    this.addedMatches,
    this.duplicateTeams,
    this.duplicateMatches,
    this.tournaments,
    this.addedTournaments,
    this.keptTournaments,
  );

  bool get hasDraftConflict =>
      existingDraft != null &&
      incomingDraft != null &&
      _stable({...existingDraft!}..remove('savedAt')) !=
          _stable({...incomingDraft!}..remove('savedAt'));

  factory BackupMergePlan.create(BackupData current, BackupData imported) {
    imported = BackupData.decode(imported.encode());
    final teams = <Team>[];
    final names = <String, String>{};
    final ids = <String>{};
    void addTeam(String name, String id, DateTime createdAt) {
      final key = TeamRepository.normalize(name);
      if (names.containsKey(key)) return;
      final cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
      var uniqueId = id;
      var suffix = 1;
      while (ids.contains(uniqueId)) {
        uniqueId = '$id-import-${suffix++}';
      }
      names[key] = cleanName;
      ids.add(uniqueId);
      teams.add(Team(id: uniqueId, name: cleanName, createdAt: createdAt));
    }

    void include(BackupData data) {
      for (final t in data.teams) {
        addTeam(t.name, t.id, t.createdAt);
      }
      for (final m in data.matches) {
        addTeam(m.teamA, 'history-${teams.length}', m.completedAt);
        addTeam(m.teamB, 'history-${teams.length}', m.completedAt);
      }
      if (data.draft != null) {
        for (final key in ['teamA', 'teamB']) {
          addTeam(
            data.draft![key] as String,
            'draft-${teams.length}',
            data.exportedAt,
          );
        }
      }
      for (final tournament in data.tournaments) {
        for (final slot in tournament.slots) {
          if (slot.name != null) {
            addTeam(
              slot.name!,
              'tournament-${teams.length}',
              tournament.createdAt,
            );
          }
        }
      }
    }

    include(current);
    final oldTeamCount = teams.length;
    var duplicateTeams = 0;
    for (final t in imported.teams) {
      if (names.containsKey(TeamRepository.normalize(t.name))) duplicateTeams++;
    }
    include(imported);
    dynamic canonical(dynamic value, [String? key]) {
      const fields = {
        'teamA',
        'teamB',
        'winner',
        'firstServer',
        'initialServer',
        'server',
        'tossWinner',
      };
      if (value is Map) {
        return value.map((k, v) => MapEntry(k as String, canonical(v, k)));
      }
      if (value is List) {
        return value
            .map((v) => canonical(v, key == 'events' ? 'winner' : null))
            .toList();
      }
      if (value is String && fields.contains(key) && value.isNotEmpty) {
        return names[TeamRepository.normalize(value)] ?? value;
      }
      return value;
    }

    VolleyballMatch match(VolleyballMatch m) =>
        VolleyballMatch.fromJson(canonical(m.toJson()) as Map<String, dynamic>);
    String signature(VolleyballMatch m) {
      final json = m.toJson();
      json['completedAt'] = m.completedAt.toUtc().toIso8601String();
      return _stable(json);
    }

    final matches = current.matches.map(match).toList();
    final byId = {for (final m in matches) m.id: m};
    final conflicts = <MatchImportConflict>[];
    var added = 0, duplicates = 0;
    for (final raw in imported.matches) {
      final incoming = match(raw), existing = byId[raw.id];
      if (existing == null) {
        matches.add(incoming);
        byId[incoming.id] = incoming;
        added++;
      } else if (signature(existing) == signature(incoming)) {
        duplicates++;
      } else {
        conflicts.add(MatchImportConflict(existing, incoming));
      }
    }
    Map<String, dynamic>? draft(Map<String, dynamic>? value) {
      if (value == null || byId.containsKey(value['id'])) return null;
      return canonical(value) as Map<String, dynamic>;
    }

    Tournament canonicalTournament(Tournament t) => t.copyWith(
      slots: t.slots
          .map(
            (s) => TournamentSlot(
              s.id,
              s.name == null
                  ? null
                  : names[TeamRepository.normalize(s.name!)] ?? s.name,
            ),
          )
          .toList(),
    );
    final tournaments = {
      for (final t in current.tournaments) t.id: canonicalTournament(t),
    };
    var addedTournaments = 0, keptTournaments = 0;
    for (final t in imported.tournaments) {
      if (tournaments.containsKey(t.id)) {
        keptTournaments++;
      } else {
        tournaments[t.id] = canonicalTournament(t);
        addedTournaments++;
      }
    }

    return BackupMergePlan._(
      current,
      teams,
      matches,
      conflicts,
      draft(current.draft),
      draft(imported.draft),
      teams.length - oldTeamCount,
      added,
      duplicateTeams,
      duplicates,
      tournaments.values.toList(),
      addedTournaments,
      keptTournaments,
    );
  }

  bool matchesCurrent(BackupData latest) =>
      _stable({
        'teams': current.toJson()['teams'],
        'matches': current.toJson()['matches'],
        'draft': current.draft,
        'tournaments': current.toJson()['tournaments'],
      }) ==
      _stable({
        'teams': latest.toJson()['teams'],
        'matches': latest.toJson()['matches'],
        'draft': latest.draft,
        'tournaments': latest.toJson()['tournaments'],
      });

  BackupData resolve({
    Map<String, bool> useIncomingMatches = const {},
    bool? useIncomingDraft,
  }) {
    final resolved = {for (final m in matches) m.id: m};
    for (final conflict in conflicts) {
      final id = conflict.existing.id;
      if (!useIncomingMatches.containsKey(id)) {
        throw StateError('Resolve every match conflict before merging.');
      }
      if (useIncomingMatches[id]!) resolved[id] = conflict.incoming;
    }
    if (hasDraftConflict && useIncomingDraft == null) {
      throw StateError('Choose which draft to keep.');
    }
    final draft = hasDraftConflict
        ? (useIncomingDraft! ? incomingDraft : existingDraft)
        : existingDraft ?? incomingDraft;
    return BackupData(
      teams,
      resolved.values.toList(),
      draft,
      DateTime.now(),
      tournaments: tournaments,
    );
  }
}
