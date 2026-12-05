import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/data/backup_repository.dart';
import 'package:volleyball_scorecard/data/match_draft_repository.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:volleyball_scorecard/models/set_rotation.dart';
import 'package:volleyball_scorecard/screens/live_match_screen.dart';
import 'package:volleyball_scorecard/screens/toss_setup_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/keyboard_support.dart';
import 'package:volleyball_scorecard/widgets/rotation_court.dart';
import 'package:volleyball_scorecard/widgets/rotation_dialogs.dart';

SetRotation initial() => SetRotation(
  initialA: [1, 2, 3, 4, 5, 6],
  initialB: [11, 12, 13, 14, 15, 16],
  firstServingA: true,
);

Future<void> tap(WidgetTester t, String text) async {
  final f = find.text(text);
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> point(WidgetTester t, String team, [int n = 1]) async {
  for (var i = 0; i < n; i++) {
    final f = find.byKey(ValueKey('point-$team'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }
}

Future<void> openCourt(WidgetTester t) async {
  await t.tap(find.byTooltip('Rotation'));
  await t.pumpAndSettle();
}

RotationCourt court(WidgetTester t) =>
    t.widget<RotationCourt>(find.byType(RotationCourt).last);
Future<void> showApp(
  WidgetTester t,
  Widget home, {
  Size size = const Size(390, 844),
}) async {
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(const SizedBox.shrink());
  await t.pumpAndSettle();
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, child) => KeyboardSupport(child: child!),
      home: home,
    ),
  );
  await t.pumpAndSettle();
}

LiveMatchScreen live({
  Map<String, dynamic>? draft,
  int bestOf = 3,
  int points = 10,
}) => LiveMatchScreen(
  teamA: 'Eagles',
  teamB: 'Falcons',
  bestOf: bestOf,
  pointsPerSet: points,
  firstServer: 'Eagles',
  teamAStartsLeft: true,
  rotation: initial(),
  draft: draft,
);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    MatchDraftRepository.available.value = false;
  });
  testWidgets(
    'opening choice requires all twelve unique numbers before scoring',
    (t) async {
      await showApp(
        t,
        TossSetupScreen(
          teamA: 'Eagles',
          teamB: 'Falcons',
          bestOf: 3,
          pointsPerSet: 10,
          initialResult: TossResult(
            winner: 'Falcons',
            choice: 'Court side',
            firstServer: 'Eagles',
            teamAStartsLeft: false,
          ),
        ),
      );
      await tap(t, 'Start Set 1');
      expect(find.text('Track player rotation?'), findsOneWidget);
      expect(find.text('Live match'), findsOneWidget);
      expect(find.byType(TossSetupScreen), findsNothing);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('rotation-left-team'))).data,
        'Falcons',
      );
      expect(
        t.widget<Text>(find.byKey(const ValueKey('rotation-right-team'))).data,
        'Eagles',
      );
      expect(
        t.getRect(find.text('Use rotation')).top,
        lessThan(t.getRect(find.text('Continue without rotation')).top),
      );
      await tap(t, 'Use rotation');
      await tap(t, 'Confirm lineup');
      expect(find.text('1–99'), findsNWidgets(12));
      final leftField = t.getRect(find.byKey(const ValueKey('lineup-B-5')));
      final rightField = t.getRect(find.byKey(const ValueKey('lineup-A-2')));
      expect(leftField.top, closeTo(rightField.top, 0.01));
      expect(leftField.width, closeTo(rightField.width, 0.01));
      for (final isA in [true, false]) {
        for (var p = 1; p <= 6; p++) {
          await t.enterText(
            find.byKey(ValueKey('lineup-${isA ? 'A' : 'B'}-$p')),
            '${isA ? p : p + 10}',
          );
        }
      }
      await t.enterText(find.byKey(const ValueKey('lineup-A-2')), '1');
      await tap(t, 'Confirm lineup');
      expect(find.text('Duplicate'), findsNWidgets(2));
      await t.enterText(find.byKey(const ValueKey('lineup-A-2')), '2');
      await tap(t, 'Confirm lineup');
      expect(find.text('Live match'), findsOneWidget);
      await openCourt(t);
      expect(court(t).a, [1, 2, 3, 4, 5, 6]);
      expect(court(t).servingA, true);
      expect(court(t).aOnLeft, false);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'receiving winner rotates, serving winner stays and undo restores',
    (t) async {
      await showApp(t, live());
      await point(t, 'Falcons');
      await point(t, 'Falcons');
      await openCourt(t);
      expect(court(t).b, [12, 13, 14, 15, 16, 11]);
      expect(court(t).servingA, false);
      await tap(t, 'Close');
      await tap(t, 'Undo last point');
      await tap(t, 'Undo last point');
      await openCourt(t);
      expect(court(t).b, initial().view.b);
      expect(court(t).servingA, true);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'substitution request, repeated request block and undo stay consistent',
    (t) async {
      await showApp(t, live());
      await point(t, 'Eagles');
      await openCourt(t);
      await tap(t, 'Substitute player');
      await t.enterText(find.byType(TextField), '7');
      await tap(t, 'Add player to this request');
      await t.enterText(find.byType(TextField), '8');
      await tap(t, 'Confirm substitution');
      expect(court(t).a, [7, 8, 3, 4, 5, 6]);
      expect(find.textContaining('Eagles: 2/6'), findsOneWidget);
      await tap(t, 'Substitute player');
      await t.enterText(find.byType(TextField), '1');
      await tap(t, 'Confirm substitution');
      expect(find.textContaining('Wait for a completed rally'), findsOneWidget);
      await tap(t, 'Cancel');
      await openCourt(t);
      await tap(t, 'Close');
      await tap(t, 'Undo last point');
      expect(find.text('Lineup changed after this point'), findsOneWidget);
      await tap(t, 'Open rotation');
      await tap(t, 'Undo last lineup change');
      await tap(t, 'Undo change');
      expect(court(t).a, initial().view.a);
      await tap(t, 'Close');
      await tap(t, 'Undo last point');
      await openCourt(t);
      expect(court(t).servingA, true);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'next set automatically requests a fresh lineup, cancelled setup blocks scoring',
    (t) async {
      await showApp(t, live());
      await point(t, 'Eagles', 10);
      await tap(t, 'Start Set 2');
      expect(find.text('Set 2 starting lineup'), findsOneWidget);
      expect(court(t).aOnLeft, false);
      expect(court(t).servingA, false);
      await tap(t, 'Back');
      final button = t.widget<FilledButton>(
        find.byKey(const ValueKey('point-Eagles')),
      );
      expect(button.onPressed, isNull);
      await tap(t, 'Set 2 starting lineup required');
      await tap(t, 'Confirm lineup');
      await point(t, 'Eagles');
      await openCourt(t);
      expect(court(t).a, [2, 3, 4, 5, 6, 1]);
      expect(t.takeException(), isNull);
    },
  );

  for (final receivingWin in [false, true]) {
    testWidgets(
      'deciding end change keeps correct server and mirrored slots (${receivingWin ? 'receiving' : 'serving'} win)',
      (t) async {
        var r = initial();
        for (var i = 0; i < 7; i++) {
          r = r.point(true);
        }
        if (receivingWin) {
          r = r.point(false);
        }
        final draft = {
          'id': 'final-set',
          'a': 7,
          'b': receivingWin ? 1 : 0,
          'set': 5,
          'aSets': 2,
          'bSets': 2,
          'server': receivingWin ? 'Falcons' : 'Eagles',
          'firstServer': 'Eagles',
          'aStartsLeft': true,
          'events': [
            for (var i = 0; i < 7; i++) 'Eagles',
            if (receivingWin) 'Falcons',
          ],
          'aTimeouts': <String>[],
          'bTimeouts': <String>[],
          'sets': <Map<String, dynamic>>[],
          'decidingTarget': 15,
          'needsDecidingSetup': false,
          'rotationEnabled': true,
          'rotationNeedsSetup': false,
          'rotation': r.toJson(),
        };
        await showApp(t, live(draft: draft, bestOf: 5, points: 25));
        await point(t, 'Eagles');
        await openCourt(t);
        expect(court(t).aOnLeft, false);
        expect(court(t).a.first, receivingWin ? 2 : 1);
        expect(court(t).servingA, true);
        expect(
          t.getCenter(find.byKey(const ValueKey('court-A-P1'))).dx,
          greaterThan(t.getCenter(find.byKey(const ValueKey('court-B-P1'))).dx),
        );
        await tap(t, 'Close');
        await tap(t, 'Undo last point');
        await openCourt(t);
        expect(court(t).aOnLeft, true);
        expect(court(t).a.first, 1);
        expect(court(t).servingA, !receivingWin);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'saved rotation resumes and backup merge preserves it; malformed data rejected',
    (t) async {
      await TeamRepository().ensureTeams(['Eagles', 'Falcons']);
      await showApp(t, live());
      await point(t, 'Falcons');
      await openCourt(t);
      await tap(t, 'Substitute player');
      await t.enterText(find.byType(TextField), '7');
      await tap(t, 'Confirm substitution');
      await tap(t, 'Close');
      await tap(t, 'Matches');
      await tap(t, 'Save draft & leave');
      final saved = (await MatchDraftRepository().load())!;
      final repository = BackupRepository();
      final backup = BackupData.decode((await repository.capture()).encode());
      await MatchDraftRepository().clear();
      await repository.restore(backup);
      final plan = await repository.prepareMerge(backup);
      await repository.merge(plan);
      final resumed = (await MatchDraftRepository().load())!;
      expect(resumed['rotation'], saved['rotation']);
      await showApp(t, live(draft: resumed));
      await openCourt(t);
      expect(court(t).a.first, 7);
      expect(court(t).b.first, 12);
      expect(court(t).servingA, false);
      final bad = backup.toJson();
      (bad['draft'] as Map)['rotation'] = {
        ...initial().toJson(),
        'initialA': [1, 1, 3, 4, 5, 6],
      };
      expect(
        () =>
            BackupData.decode(Uint8List.fromList(utf8.encode(jsonEncode(bad)))),
        throwsFormatException,
      );
      expect(
        (await MatchDraftRepository().load())!['rotation'],
        saved['rotation'],
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'completed scorecards preserve each lineup and backup round trip',
    (t) async {
      await TeamRepository().ensureTeams(['Eagles', 'Falcons']);
      await showApp(t, live());
      await point(t, 'Eagles', 10);
      await tap(t, 'Start Set 2');
      await tap(t, 'Confirm lineup');
      await point(t, 'Eagles', 10);
      await tap(t, 'Finish match');
      final saved = (await MatchRepository().getAll()).single;
      expect(saved.sets.length, 2);
      expect(saved.sets.first.rotation!.view.a.first, 1);
      expect(saved.sets.last.rotation!.view.a.first, 2);
      final decoded = BackupData.decode(
        (await BackupRepository().capture()).encode(),
      );
      expect(
        decoded.matches.single.sets.last.rotation!.toJson(),
        saved.sets.last.rotation!.toJson(),
      );
      expect(find.byTooltip('Rotation'), findsNothing);
      final details = find.text('Lineups and substitutions').last;
      await t.ensureVisible(details);
      await t.tap(details);
      await t.pumpAndSettle();
      expect(find.text('Positions at end of play'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'lineup input and confirmation stay accessible with a phone keyboard',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 568);
      addTearDown(t.view.reset);
      await showApp(
        t,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => setupRotation(
                context,
                teamA: 'Eagles',
                teamB: 'Falcons',
                set: 1,
                aOnLeft: true,
                firstServingA: true,
              ),
              child: const Text('Open lineup'),
            ),
          ),
        ),
        size: const Size(320, 568),
      );
      await tap(t, 'Open lineup');
      final input = find.byKey(const ValueKey('lineup-B-4'));
      await t.ensureVisible(input);
      await t.tap(input);
      await t.enterText(input, '14');
      t.view.viewInsets = const FakeViewPadding(bottom: 290);
      await t.pumpAndSettle();
      expect(t.getRect(input).bottom, lessThanOrEqualTo(278));
      await t.ensureVisible(find.text('Confirm lineup'));
      expect(
        t.getRect(find.text('Confirm lineup')).bottom,
        lessThanOrEqualTo(278),
      );
      expect(t.takeException(), isNull);
    },
  );
}
