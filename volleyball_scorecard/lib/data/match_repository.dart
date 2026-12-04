import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/volleyball_match.dart';

class MatchRepository {
  static final changes = ValueNotifier<int>(0);
  static const _storageKey = 'completed_matches';
  late final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<List<VolleyballMatch>> getAll() async {
    final rawMatches = await _preferences.getStringList(_storageKey) ?? [];
    final matches = rawMatches
        .map(
          (rawMatch) => VolleyballMatch.fromJson(
            jsonDecode(rawMatch) as Map<String, dynamic>,
          ),
        )
        .toList();
    matches.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return matches;
  }

  Future<void> save(VolleyballMatch match) async {
    final matches = await getAll();
    await _preferences.setStringList(_storageKey, [
      jsonEncode(match.toJson()),
      ...matches
          .where((item) => item.id != match.id)
          .map((item) => jsonEncode(item.toJson())),
    ]);
    final saved = await getAll();
    if (!saved.any(
      (item) => jsonEncode(item.toJson()) == jsonEncode(match.toJson()),
    )) {
      throw StateError('Match storage verification failed');
    }
    changes.value++;
  }

  Future<void> replaceAll(
    List<VolleyballMatch> matches, {
    bool notify = true,
  }) async {
    final encoded = matches.map((match) => jsonEncode(match.toJson())).toList();
    await _preferences.setStringList(_storageKey, encoded);
    if (!listEquals(await _preferences.getStringList(_storageKey), encoded)) {
      throw StateError('Match storage verification failed.');
    }
    if (notify) changes.value++;
  }
}
