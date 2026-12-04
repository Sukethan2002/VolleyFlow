import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/app/app.dart';
import 'package:volleyball_scorecard/data/match_draft_repository.dart';
import 'package:volleyball_scorecard/screens/live_match_screen.dart';
import 'package:volleyball_scorecard/screens/tournament/create_tournament_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/keyboard_support.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    MatchDraftRepository.available.value = false;
  });

  Future<void> phone(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    await tester.binding.setSurfaceSize(size);
    addTearDown(() {
      tester.view.resetViewInsets();
      tester.view.resetDevicePixelRatio();
      tester.binding.setSurfaceSize(null);
    });
  }

  Future<void> keyboard(WidgetTester tester, double bottom) async {
    tester.view.viewInsets = FakeViewPadding(bottom: bottom);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }

  void visibleAboveKeyboard(WidgetTester tester, Finder field, double top) {
    final rect = tester.getRect(field);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(top + 1));
    expect(tester.takeException(), isNull);
  }

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets('New Match input stays above keyboard at $size', (
      tester,
    ) async {
      await phone(tester, size);
      await tester.pumpWidget(const VolleyballScorecardApp());
      await tester.pumpAndSettle();
      final field = find.byType(TextField).at(1);
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.enterText(field, 'Falcons');
      final bottom = size.height > 400 ? 280.0 : 150.0;
      await keyboard(tester, bottom);
      visibleAboveKeyboard(
        tester,
        find.byType(EditableText).at(1),
        size.height - bottom,
      );
      expect(tester.widget<TextField>(field).controller!.text, 'Falcons');
      await keyboard(tester, 0);
      expect(find.text('Rankings'), findsOneWidget);
    });
  }

  for (final tab in ['Teams', 'Matches', 'Rankings']) {
    testWidgets('$tab search scrolls with a short keyboard viewport', (
      tester,
    ) async {
      await phone(tester, const Size(320, 568));
      await tester.pumpWidget(const VolleyballScorecardApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      final index = tab == 'Teams' ? 1 : 0;
      final field = find.byType(TextField).at(index);
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.enterText(field, 'Eagles');
      await keyboard(tester, 300);
      visibleAboveKeyboard(tester, find.byType(EditableText).at(index), 268);
    });
  }

  testWidgets('stop reason and confirmation remain reachable above keyboard', (
    tester,
  ) async {
    await phone(tester, const Size(320, 568));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => KeyboardSupport(child: child!),
        home: const LiveMatchScreen(
          teamA: 'Eagles',
          teamB: 'Falcons',
          bestOf: 3,
          pointsPerSet: 25,
          firstServer: 'Eagles',
          teamAStartsLeft: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Stop match'));
    await tester.tap(find.text('Stop match'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Heavy rain and unsafe court conditions. ' * 4,
    );
    await keyboard(tester, 280);
    visibleAboveKeyboard(tester, find.byType(EditableText), 288);
    await tester.ensureVisible(find.text('Stop & save match'));
    await tester.pumpAndSettle();
    visibleAboveKeyboard(tester, find.text('Stop & save match'), 288);
    await tester.tap(find.text('Stop & save match'));
    await tester.pumpAndSettle();
    expect(find.text('Match stopped'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tournament venue remains visible while typing', (tester) async {
    await phone(tester, const Size(320, 568));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => KeyboardSupport(child: child!),
        home: const CreateTournamentScreen(),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('tournament-venue'));
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.enterText(field, 'Main court');
    await keyboard(tester, 280);
    final editable = find.descendant(
      of: field,
      matching: find.byType(EditableText),
    );
    visibleAboveKeyboard(tester, editable, 288);
  });
}
