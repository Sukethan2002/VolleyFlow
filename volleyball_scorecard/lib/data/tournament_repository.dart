import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tournament.dart';

class TournamentRepository {
  static final changes = ValueNotifier<int>(0);
  final _preferences = SharedPreferencesAsync();
  static const _key = 'tournaments_v1';

  Future<List<Tournament>> getAll() async {
    final raw = await _preferences.getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((t) => Tournament.fromJson(Map<String, dynamic>.from(t as Map)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> replaceAll(List<Tournament> tournaments) async {
    if (tournaments.map((t) => t.id).toSet().length != tournaments.length) {
      throw const FormatException('Duplicate tournament IDs.');
    }
    for (final t in tournaments) {
      t.validate();
    }
    final encoded = jsonEncode(tournaments.map((t) => t.toJson()).toList());
    await _preferences.setString(_key, encoded);
    if (await _preferences.getString(_key) != encoded) {
      throw StateError('Tournament could not be saved.');
    }
    changes.value++;
  }

  Future<void> save(Tournament tournament) async {
    final all = await getAll();
    final index = all.indexWhere((t) => t.id == tournament.id);
    if (index < 0) {
      all.add(tournament);
    } else {
      all[index] = tournament;
    }
    await replaceAll(all);
  }

  Future<void> delete(String id) async =>
      replaceAll((await getAll()).where((t) => t.id != id).toList());
}
