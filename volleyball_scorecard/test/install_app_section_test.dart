import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/install_app_section.dart';

void main() {
  testWidgets(
    'phone shows Android and iPhone installation inline without a dialog',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: InstallAppSection(),
            ),
          ),
        ),
      );
      expect(find.text('Android'), findsOneWidget);
      expect(find.text('iPhone'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.text('Download Android APK · v1.0.0'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('not available on this website yet'),
        findsOneWidget,
      );
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Android click gives installation steps and iPhone help stays inline',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: InstallAppSection(download: () async => true),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Android'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Download started.'), findsOneWidget);
      expect(find.textContaining('Tap Install, then Open.'), findsOneWidget);
      await tester.ensureVisible(find.text('More iPhone help'));
      await tester.tap(find.text('More iPhone help'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Scroll the Share menu'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
    },
  );
}
