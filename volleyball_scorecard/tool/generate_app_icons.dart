// Run with flutter test --no-pub tool/generate_app_icons.dart.
// Packages the user-approved artwork at each platform's icon sizes.
// Optional lossless compression afterward: python tool/optimize_images.py.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('package approved VolleyFlow app artwork', () async {
    final bytes = await File(
      'assets/branding/volleyflow-approved.png',
    ).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final source = (await codec.getNextFrame()).image;
    Future<void> save(String path, int size, {double inset = 0}) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawColor(const ui.Color(0xFF020C3A), ui.BlendMode.src);
      final margin = size * inset;
      canvas.drawImageRect(
        source,
        ui.Rect.fromLTWH(
          0,
          0,
          source.width.toDouble(),
          source.height.toDouble(),
        ),
        ui.Rect.fromLTWH(margin, margin, size - margin * 2, size - margin * 2),
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      final picture = recorder.endRecording();
      final output = await picture.toImage(size, size);
      final png = await output.toByteData(format: ui.ImageByteFormat.png);
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(png!.buffer.asUint8List());
      output.dispose();
      picture.dispose();
    }

    await save('assets/branding/volleyflow-logo.png', 256);
    for (final entry in {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      await save(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }
    for (final entry in {
      'mdpi': 108,
      'hdpi': 162,
      'xhdpi': 216,
      'xxhdpi': 324,
      'xxxhdpi': 432,
    }.entries) {
      await save(
        'android/app/src/main/res/drawable-${entry.key}/ic_launcher_foreground.png',
        entry.value,
        inset: 0.16,
      );
    }
    for (final size in [192, 512]) {
      await save('web/icons/Icon-$size.png', size);
      await save('web/icons/Icon-maskable-$size.png', size, inset: 0.1);
    }
    await save('web/icons/apple-touch-icon.png', 180, inset: 0.04);
    await save('web/favicon-volleyflow-32.png', 32);
    await save('web/favicon-volleyflow-16.png', 16);
    source.dispose();
    codec.dispose();
  });
}
