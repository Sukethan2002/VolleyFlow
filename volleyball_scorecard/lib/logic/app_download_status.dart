import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppDownloadStatus {
  static const storageKey = 'android_apk_download_requested_v1';
  // Null until local preferences have loaded, to avoid flashing the shortcut.
  static final requested = ValueNotifier<bool?>(null);

  static Future<void> load() async {
    try {
      final saved = await SharedPreferencesAsync().getBool(storageKey) ?? false;
      // A download may have started while the preference read was in flight.
      requested.value = requested.value == true || saved;
    } catch (_) {
      requested.value ??= false;
    }
  }

  static Future<void> recordDownloadStarted() async {
    requested.value = true;
    try {
      await SharedPreferencesAsync().setBool(storageKey, true);
    } catch (_) {
      // A preference failure must not turn a successful download into an error.
    }
  }
}
