import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/app/app.dart';
import 'package:volleyball_scorecard/screens/how_to_use_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/developer_contact.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets(
    'small phone opens the offline guide and returns to Settings contact footer',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const VolleyballScorecardApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('How to use'));
      await tester.tap(find.text('How to use'));
      await tester.pumpAndSettle();
      expect(find.byType(HowToUseScreen), findsOneWidget);
      expect(find.text('Start a match'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Install and use offline'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Install and use offline'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('On iPhone, open the website in Safari'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(DeveloperContact.email));
      expect(find.text('Need help?'), findsOneWidget);
      expect(
        find.text('© 2026 VolleyFlow. All rights reserved.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'contact opens correct mailto and provides a working copy fallback',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Uri? opened;
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: DeveloperContact(
                openEmail: (uri) async {
                  opened = uri;
                  return false;
                },
              ),
            ),
          ),
        ),
      );
      expect(opened, isNull);
      await tester.tap(find.text(DeveloperContact.email));
      await tester.pumpAndSettle();
      expect(opened, Uri(scheme: 'mailto', path: DeveloperContact.email));
      expect(
        find.textContaining('Could not open an email app.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.longPress(find.text(DeveloperContact.email));
      await tester.pumpAndSettle();
      expect(copied, DeveloperContact.email);
      expect(find.text('Email address copied.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
