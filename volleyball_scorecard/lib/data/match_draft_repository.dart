import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'match_repository.dart';

class MatchDraftRepository {
  static final available = ValueNotifier<bool>(false);
  static const _key = 'live_match_draft_v1';
  late final _preferences = SharedPreferencesAsync();

  Future<Map<String, dynamic>?> load() async {
    final raw = await _preferences.getString(_key);
    if (raw == null) {
      available.value = false;
      return null;
    }
    final draft = jsonDecode(raw) as Map<String, dynamic>;
    if (draft['version'] != 1) {
      throw const FormatException('Unsupported draft version');
    }
    if ((await MatchRepository().getAll()).any((m) => m.id == draft['id'])) {
      await clear();
      return null;
    }
    available.value = true;
    return draft;
  }

  Future<void> save(Map<String, dynamic> draft) async {
    final encoded = jsonEncode(draft);
    await _preferences.setString(_key, encoded);
    if (await _preferences.getString(_key) != encoded) {
      throw StateError('Draft could not be verified');
    }
    available.value = true;
  }

  Future<void> clear() async {
    await _preferences.remove(_key);
    available.value = false;
  }
}
