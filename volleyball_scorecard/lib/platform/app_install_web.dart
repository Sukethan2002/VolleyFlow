import 'dart:js_interop';

@JS('volleyFlowDownloadApk')
external JSPromise<JSBoolean> _downloadApk();

Future<bool> downloadAndroidApp() async => (await _downloadApk().toDart).toDart;

@JS('volleyFlowIsInstalled')
external JSBoolean _isInstalled();
@JS('volleyFlowWatchInstallation')
external void _watch(JSFunction listener);
@JS('volleyFlowUnwatchInstallation')
external void _unwatch(JSFunction listener);

bool isInstalledWebApp() {
  try {
    return _isInstalled().toDart;
  } catch (_) {
    return false;
  }
}

void Function() watchAppInstallation(void Function() onChange) {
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
