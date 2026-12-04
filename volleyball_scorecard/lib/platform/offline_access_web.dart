import 'dart:js_interop';

@JS('volleyFlowOfflineStatus')
external JSString _status();
@JS('volleyFlowWatchOffline')
external void _watch(JSFunction listener);
@JS('volleyFlowUnwatchOffline')
external void _unwatch(JSFunction listener);
@JS('volleyFlowRetryOffline')
external void _retry();

String offlineAccessStatus() {
  try {
    return _status().toDart;
  } catch (_) {
    return 'unsupported';
  }
}

void retryOfflineAccess() {
  try {
    _retry();
  } catch (_) {}
}

void Function() watchOfflineAccess(void Function() onChange) {
  final listener = onChange.toJS;
  try {
    _watch(listener);
  } catch (_) {
    return () {};
  }
  return () {
    try {
      _unwatch(listener);
    } catch (_) {}
  };
}
