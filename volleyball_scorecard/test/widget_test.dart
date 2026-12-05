import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/app/app.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:volleyball_scorecard/data/match_draft_repository.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/screens/toss_setup_screen.dart';

void main() {
  setUp(() {
    MatchDraftRepository.available.value = false;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  for (final finish in [false, true]) {
    for (final editSetup in [false, true]) {
      testWidgets(
        '${finish ? 'completed' : 'stopped'} match clears New Match after ${editSetup ? 'editing setup with Back' : 'normal setup'}',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(const VolleyballScorecardApp());
          await tester.enterText(find.byType(TextField).at(0), 'Eagles');
          await tester.enterText(find.byType(TextField).at(1), 'Falcons');
          await tester.ensureVisible(find.text('More'));
          await tester.tap(find.text('More'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('10 points'));
          await tester.pumpAndSettle();
          Future<void> openToss() async {
            await tester.ensureVisible(find.text('Continue to toss setup'));
            await tester.tap(find.text('Continue to toss setup'));
            await tester.pumpAndSettle();
          }

          await openToss();
          if (editSetup) {
            await tester.tap(find.byTooltip('Back'));
            await tester.pumpAndSettle();
            expect(
              tester
                  .widget<TextField>(find.byType(TextField).at(0))
                  .controller!
                  .text,
              'Eagles',
            );
            await openToss();
          }
          await tester.ensureVisible(find.text('Start Set 1'));
          await tester.tap(find.text('Start Set 1'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Continue without rotation'));
          await tester.pumpAndSettle();
          if (finish) {
            for (var set = 1; set <= 2; set++) {
              for (var point = 0; point < 10; point++) {
                await tester.ensureVisible(
                  find.byKey(const ValueKey('point-Eagles')),
                );
                await tester.tap(find.byKey(const ValueKey('point-Eagles')));
                await tester.pumpAndSettle();
              }
              await tester.tap(
                find.text(set == 1 ? 'Start Set 2' : 'Finish match'),
              );
              await tester.pumpAndSettle();
            }
          } else {
            await tester.ensureVisible(find.text('Stop match'));
            await tester.tap(find.text('Stop match'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Keep playing'));
            await tester.pumpAndSettle();
            expect(find.text('Live match'), findsOneWidget);
            expect(await MatchRepository().getAll(), isEmpty);
            await tester.tap(find.text('Stop match'));
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField), 'Heavy rain');
            await tester.tap(find.text('Stop & save match'));
            await tester.pumpAndSettle();
          }
          final matches = await MatchRepository().getAll();
          expect(matches.length, 1);
          expect(matches.single.isStopped, !finish);
          await tester.tap(find.text('New Match'));
          await tester.pumpAndSettle();
          for (final field in tester.widgetList<TextField>(
            find.byType(TextField),
          )) {
            expect(field.controller!.text, isEmpty);
          }
          expect(find.byType(TextField), findsNWidgets(2));
          expect(find.text('25 points'), findsOneWidget);
          expect(await MatchDraftRepository().load(), isNull);
          await tester.enterText(find.byType(TextField).at(0), 'Tigers');
          await tester.enterText(find.byType(TextField).at(1), 'Lions');
          await openToss();
          final toss = tester.widget<TossSetupScreen>(
            find.byType(TossSetupScreen),
          );
          expect(toss.bestOf, 3);
          expect(toss.pointsPerSet, 25);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'New Match has no Leave; toss and live Leave require confirmation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const VolleyballScorecardApp());
      expect(find.text('Leave'), findsNothing);
      Future<void> enterMatch() async {
        await tester.enterText(find.byType(TextField).at(0), 'Eagles');
        await tester.enterText(find.byType(TextField).at(1), 'Falcons');
        await tester.ensureVisible(find.text('Continue to toss setup'));
        await tester.tap(find.text('Continue to toss setup'));
        await tester.pumpAndSettle();
      }

      await enterMatch();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard & start new'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        '',
      );
      await enterMatch();
      await tester.ensureVisible(find.text('Start Set 1'));
      await tester.tap(find.text('Start Set 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue without rotation'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('point-Eagles')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Leave'));
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard & start new'));
      await tester.pumpAndSettle();
      expect(find.text('Live match'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        '',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('toss exit offers keep, save and discard setup', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.enterText(find.byType(TextField).at(0), 'Eagles');
    await tester.enterText(find.byType(TextField).at(1), 'Falcons');
    await tester.ensureVisible(find.text('Continue to toss setup'));
    await tester.tap(find.text('Continue to toss setup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Falcons').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rankings'));
    await tester.pumpAndSettle();
    expect(find.text('Leave toss setup?'), findsOneWidget);
    expect(find.text('Browse & keep setup'), findsNothing);
    expect(find.text('Save setup & leave'), findsOneWidget);
    await tester.tap(find.text('Keep setting up'));
    await tester.pumpAndSettle();
    expect(find.byType(TossSetupScreen), findsOneWidget);
    expect(
      find.textContaining('Falcons chose serve or receive.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Matches'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard setup'));
    await tester.pumpAndSettle();
    expect(find.text('Past Matches'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
    expect(await MatchDraftRepository().load(), isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('toss Back restores match details without a popup or draft', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.enterText(find.byType(TextField).at(0), 'Eagles');
    await tester.enterText(find.byType(TextField).at(1), 'Falcons');
    await tester.tap(find.text('Best of 5'));
    await tester.ensureVisible(find.text('More'));
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20 points'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to toss setup'));
    await tester.tap(find.text('Continue to toss setup'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Leave toss setup?'), findsNothing);
    expect(find.byType(TossSetupScreen), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      'Eagles',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      'Falcons',
    );
    expect(await MatchDraftRepository().load(), isNull);
    await tester.ensureVisible(find.text('Continue to toss setup'));
    await tester.tap(find.text('Continue to toss setup'));
    await tester.pumpAndSettle();
    final toss = tester.widget<TossSetupScreen>(find.byType(TossSetupScreen));
    expect(toss.bestOf, 5);
    expect(toss.pointsPerSet, 20);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TossSetupScreen), findsNothing);
    expect(find.text('Leave toss setup?'), findsNothing);
    expect(await MatchDraftRepository().load(), isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('saved toss choices resume after browsing and restarting', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.enterText(find.byType(TextField).at(0), 'Eagles');
    await tester.enterText(find.byType(TextField).at(1), 'Falcons');
    await tester.ensureVisible(find.text('Continue to toss setup'));
    await tester.tap(find.text('Continue to toss setup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Falcons').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rankings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save setup & leave'));
    await tester.pumpAndSettle();
    expect(find.byType(TossSetupScreen), findsNothing);
    expect(find.text('Resume'), findsOneWidget);
    final saved = await MatchDraftRepository().load();
    expect(saved!['stage'], 'toss');
    expect(saved['tossWinner'], 'Falcons');
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Falcons chose serve or receive.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Matches'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save setup & leave'));
    await tester.pumpAndSettle();
    expect(find.text('Past Matches'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.byType(TossSetupScreen), findsOneWidget);
    expect(
      find.textContaining('Falcons chose serve or receive.'),
      findsOneWidget,
    );
    final resumed = await MatchDraftRepository().load();
    expect(resumed, saved);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(TossSetupScreen), findsNothing);
    expect(find.text('Leave toss setup?'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      'Eagles',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      'Falcons',
    );
    expect(await MatchDraftRepository().load(), isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('save draft, browse, reopen app and resume preserved scoring', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.enterText(find.byType(TextField).at(0), 'Eagles');
    await tester.enterText(find.byType(TextField).at(1), 'Falcons');
    await tester.ensureVisible(find.text('Continue to toss setup'));
    await tester.tap(find.text('Continue to toss setup'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start Set 1'));
    await tester.tap(find.text('Start Set 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue without rotation'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('point-Eagles')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('timeout-Eagles')));
    await tester.tap(find.byKey(const ValueKey('timeout-Eagles')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record time-out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rankings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save draft & leave'));
    await tester.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
    final draft = await MatchDraftRepository().load();
    expect(draft!['a'], 1);
    expect(draft['aTimeouts'], ['1–0']);
    // Dispose all routes, keeping only the simulated device storage.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.pumpAndSettle();
    expect(find.text('Match draft saved'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.text('Live match'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Time-out 1/2'), findsOneWidget);
    await tester.ensureVisible(find.text('Undo last point'));
    await tester.tap(find.text('Undo last point'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'keep match live across tabs and return with score banner or plus',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const VolleyballScorecardApp());
      await tester.enterText(find.byType(TextField).at(0), 'Eagles');
      await tester.enterText(find.byType(TextField).at(1), 'Falcons');
      await tester.ensureVisible(find.text('Continue to toss setup'));
      await tester.tap(find.text('Continue to toss setup'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start Set 1'));
      await tester.tap(find.text('Start Set 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue without rotation'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('point-Eagles')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rankings'));
      await tester.pumpAndSettle();
      expect(find.text('Keep match live'), findsOneWidget);
      await tester.tap(find.text('Keep scoring'));
      await tester.pumpAndSettle();
      expect(find.text('Live match'), findsOneWidget);
      await tester.tap(find.text('Rankings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep match live'));
      await tester.pumpAndSettle();
      expect(find.text('Eagles 1 — 0 Falcons'), findsOneWidget);
      await tester.tap(find.text('Matches'));
      await tester.pumpAndSettle();
      expect(find.text('Past Matches'), findsOneWidget);
      await tester.tap(find.text('Eagles 1 — 0 Falcons'));
      await tester.pumpAndSettle();
      expect(find.text('Live match'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.text('Rankings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep match live'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Live Match'));
      await tester.pumpAndSettle();
      expect(find.text('Live match'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.text('Rankings'));
      await tester.pumpAndSettle();
      expect(find.text('Discard match'), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Stop match'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rain stopped play');
      await tester.tap(find.text('Stop & save match'));
      await tester.pumpAndSettle();
      expect(find.text('Eagles 1 — 0 Falcons'), findsNothing);
      expect(find.text('Match stopped'), findsOneWidget);
      expect(find.text('Reason: Rain stopped play'), findsOneWidget);
      expect(find.text('New Match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('team suggestions match letters and fill selected names', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await TeamRepository().ensureTeams(['Eagles', 'East Stars', 'Falcons']);
    await tester.pumpWidget(const VolleyballScorecardApp());
    await tester.enterText(find.byType(TextField).at(0), 'EA');
    await tester.pumpAndSettle();
    expect(find.text('Eagles'), findsOneWidget);
    expect(find.text('East Stars'), findsOneWidget);
    expect(find.text('Falcons'), findsNothing);
    await tester.tap(find.text('Eagles'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      'Eagles',
    );
    await tester.enterText(find.byType(TextField).at(1), 'ea');
    await tester.pumpAndSettle();
    expect(find.text('East Stars'), findsOneWidget);
    // The selected first team is excluded from the second team's suggestions.
    expect(find.text('Eagles'), findsOneWidget);
    await tester.tap(find.text('East Stars'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      'East Stars',
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'phone navigation opens toss and live match without layout errors',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const VolleyballScorecardApp());
      await tester.enterText(find.byType(TextField).at(0), 'Eagles');
      await tester.enterText(find.byType(TextField).at(1), 'Falcons');
      await tester.ensureVisible(find.text('Continue to toss setup'));
      await tester.tap(find.text('Continue to toss setup'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('VolleyFlow'), findsOneWidget);
      await tester.ensureVisible(find.text('Start Set 1'));
      await tester.tap(find.text('Start Set 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue without rotation'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Live match'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Edit toss details'), findsOneWidget);
      expect(find.text('Discard match'), findsNothing);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Live match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('shows the New Match setup screen', (WidgetTester tester) async {
    await tester.pumpWidget(const VolleyballScorecardApp());

    expect(find.text('New Match'), findsWidgets);
    expect(find.text('Team A'), findsOneWidget);
    expect(find.text('Continue to toss setup'), findsOneWidget);
  });

  testWidgets('opens toss setup after entering both teams', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    await tester.pumpWidget(const VolleyballScorecardApp());

    await tester.enterText(find.byType(TextField).at(0), 'Eagles');
    await tester.enterText(find.byType(TextField).at(1), 'Falcons');
    await tester.tap(find.text('Continue to toss setup'));
    await tester.pumpAndSettle();

    expect(find.text('Toss setup'), findsWidgets);
    expect(
      (await TeamRepository().getAll()).map((t) => t.name),
      containsAll(['Eagles', 'Falcons']),
    );
    expect(find.text('Start Set 1'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });
}
