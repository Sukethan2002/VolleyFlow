// Run after flutter build web --pwa-strategy=none --no-web-resources-cdn.
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final root = Directory('build/web').absolute;
  final files = <String>[];
  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final path = entity.path
        .substring(root.path.length + 1)
        .replaceAll('\\', '/');
    if (path.split('/').any((part) => part.startsWith('.')) ||
        path.startsWith('downloads/') ||
        path.endsWith('.apk') ||
        path.endsWith('.symbols') ||
        {
          'flutter_service_worker.js',
          'offline-assets.json',
          'vercel.json',
          '_headers',
          'version.json',
        }.contains(path)) {
      continue;
    }
    // The bootstrap forces the full CanvasKit variant on every browser.
    if (path.startsWith('canvaskit/') &&
        !{
          'canvaskit/canvaskit.js',
          'canvaskit/canvaskit.wasm',
        }.contains(path)) {
      continue;
    }
    files.add(path);
  }
  files.sort();
  for (final required in [
    'index.html',
    'main.dart.js',
    'flutter_bootstrap.js',
    'offline.js',
    'install.js',
    'canvaskit/canvaskit.js',
    'canvaskit/canvaskit.wasm',
    'assets/FontManifest.json',
    'assets/assets/fonts/roboto-regular.ttf',
  ]) {
    if (!files.contains(required)) {
      throw StateError('Missing offline asset: $required');
    }
  }
  final manifest = {
    'version': DateTime.now().toUtc().microsecondsSinceEpoch.toString(),
    'files': files,
  };
  final template = await File('tool/offline_worker.js').readAsString();
  final worker = template.replaceFirst(
    '/*__OFFLINE_BUILD__*/null',
    jsonEncode(manifest),
  );
  await File('${root.path}/flutter_service_worker.js').writeAsString(worker);
  await File(
    '${root.path}/offline-assets.json',
  ).writeAsString(jsonEncode(manifest));
  stdout.writeln(
    'Offline worker ready: ${files.length} bundled files; no APKs or deployment metadata.',
  );
}
