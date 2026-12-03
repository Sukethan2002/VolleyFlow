import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/logic/app_download_status.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/web_download_shortcut.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    AppDownloadStatus.requested.value = null;
  });

  testWidgets(
    'phone shortcut opens scrollable Android and iPhone menu and hides after download',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            appBar: AppBar(actions: const [WebDownloadShortcut()]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Install app'));
      await tester.pumpAndSettle();
      expect(find.text('Download VolleyFlow'), findsOneWidget);
      expect(find.text('Android'), findsOneWidget);
      expect(find.text('iPhone'), findsOneWidget);
      await tester.ensureVisible(find.text('More iPhone help'));
      await tester.tap(find.text('More iPhone help'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Scroll the Share menu'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Close download options'));
      await tester.tap(find.byTooltip('Close download options'));
      await tester.pumpAndSettle();
      await AppDownloadStatus.recordDownloadStarted();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Install app'), findsNothing);
      AppDownloadStatus.requested.value = null;
      await AppDownloadStatus.load();
      expect(AppDownloadStatus.requested.value, true);
      expect(tester.takeException(), isNull);
    },
  );
}
