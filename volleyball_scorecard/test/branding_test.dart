import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/app_brand_header.dart';

class MissingLogoBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      throw FlutterError('Missing asset');
}

void main() {
  testWidgets('approved logo is bundled and decodes correctly', (tester) async {
    final data = await rootBundle.load('assets/branding/volleyflow-logo.png');
    expect(data.lengthInBytes, greaterThan(1000));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(appBar: AppBrandHeader(showSettings: false)),
      ),
    );
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as AssetImage).assetName,
      'assets/branding/volleyflow-logo.png',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unavailable logo uses fixed size fallback without overflowing header',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DefaultAssetBundle(
            bundle: MissingLogoBundle(),
            child: const Scaffold(appBar: AppBrandHeader(showSettings: false)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.sports_volleyball), findsOneWidget);
      expect(find.text('VolleyFlow'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
