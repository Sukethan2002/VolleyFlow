import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

import '../models/team.dart';
import 'match_repository.dart';
import 'match_draft_repository.dart';
import 'tournament_repository.dart';
import '../models/tournament.dart';

class TeamRepository {
  static const _storageKey = 'saved_teams';
  late final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  static String normalize(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  Future<List<Team>> ensureTeams(Iterable<String> names) async {
    final teams = await getAll();
    var changed = false;
    for (final rawName in names) {
      final name = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (name.isEmpty ||
          teams.any((t) => normalize(t.name) == normalize(name))) {
        continue;
      }
      teams.add(
        Team(
          id: '${DateTime.now().microsecondsSinceEpoch}-${teams.length}',
          name: name,
          createdAt: DateTime.now(),
        ),
      );
      changed = true;
    }
    if (changed) await saveAll(teams);
    return teams;
  }

  Future<List<Team>> includeMatchTeams() async {
    final matches = await MatchRepository().getAll();
    return ensureTeams(matches.expand((m) => [m.teamA, m.teamB]));
  }

  Future<int> relatedMatchCount(Team team) async =>
      (await MatchRepository().getAll())
          .where(
            (m) =>
                normalize(m.teamA) == normalize(team.name) ||
                normalize(m.teamB) == normalize(team.name),
          )
          .length;

  Future<void> deleteWithMatches(Team team) async {
    final teams = await getAll();
    final repository = MatchRepository();
    final matches = await repository.getAll();
    final drafts = MatchDraftRepository();
    final draft = await drafts.load();
    final tournaments = await TournamentRepository().getAll();
    final updatedTournaments = tournaments
        .map(
          (t) => t.copyWith(
            slots: t.slots
                .map(
                  (slot) =>
                      slot.name != null &&
                          normalize(slot.name!) == normalize(team.name)
                      ? TournamentSlot(slot.id)
                      : slot,
                )
                .toList(),
          ),
        )
        .toList();
    final relatedDraft =
        draft != null &&
        (normalize(draft['teamA'] as String) == normalize(team.name) ||
            normalize(draft['teamB'] as String) == normalize(team.name));
    final remaining = matches
        .where(
          (m) =>
              normalize(m.teamA) != normalize(team.name) &&
              normalize(m.teamB) != normalize(team.name),
        )
        .toList();
    try {
      await repository.replaceAll(remaining, notify: false);
      await saveAll(teams.where((t) => t.id != team.id).toList());
      if (relatedDraft) await drafts.clear();
      await TournamentRepository().replaceAll(updatedTournaments);
    } catch (_) {
      await repository.replaceAll(matches, notify: false);
      await saveAll(teams);
      if (relatedDraft) await drafts.save(draft);
      await TournamentRepository().replaceAll(tournaments);
      rethrow;
    }
    MatchRepository.changes.value++;
  }

  Future<List<Team>> getAll() async {
    final savedTeams = await _preferences.getStringList(_storageKey) ?? [];

    return savedTeams
        .map((team) => Team.fromJson(jsonDecode(team) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<void> saveAll(List<Team> teams) async {
    final encoded = teams.map((team) => jsonEncode(team.toJson())).toList();
    await _preferences.setStringList(_storageKey, encoded);
    if (!listEquals(await _preferences.getStringList(_storageKey), encoded)) {
      throw StateError('Team storage verification failed.');
    }
  }
}
