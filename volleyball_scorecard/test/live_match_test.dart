import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/models/volleyball_match.dart';
import 'package:volleyball_scorecard/screens/live_match_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/logic/volleyball_rules.dart';
import 'package:volleyball_scorecard/logic/team_standings.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class MemoryMatches extends MatchRepository {
  final List<VolleyballMatch> matches = [];
  bool failSave = false;

  @override
  Future<void> save(VolleyballMatch match) async {
    if (failSave) throw StateError('Simulated storage failure');
    matches.add(match);
  }
}

Future<void> score(WidgetTester tester, String team, int points) async {
  for (var i = 0; i < points; i++) {
    await tester.ensureVisible(find.byKey(ValueKey('point-$team')));
    await tester.tap(find.byKey(ValueKey('point-$team')));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  testWidgets(
    'editing opening toss preserves points and timeouts and saves corrections',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = MemoryMatches();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LiveMatchScreen(
            teamA: 'Eagles',
            teamB: 'Falcons',
            bestOf: 3,
            pointsPerSet: 10,
            firstServer: 'Eagles',
            teamAStartsLeft: true,
            tossWinner: 'Eagles',
            repository: repository,
          ),
        ),
      );
      await score(tester, 'Eagles', 3);
      await tester.ensureVisible(find.byKey(const ValueKey('timeout-Eagles')));
      await tester.tap(find.byKey(const ValueKey('timeout-Eagles')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Record time-out'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Edit toss details'), findsOneWidget);
      await tester.tap(find.text('Falcons').first);
      await tester.tap(find.text('Court side'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Falcons').at(1));
      await tester.tap(find.text('Falcons').at(1));
      await tester.ensureVisible(find.text('Save toss changes'));
      await tester.tap(find.text('Save toss changes'));
      await tester.pumpAndSettle();
      expect(find.text('Toss winner: Falcons'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Time-out 1/2'), findsOneWidget);
      expect(
        tester.getCenter(find.byKey(const ValueKey('point-Eagles'))).dx,
        greaterThan(
          tester.getCenter(find.byKey(const ValueKey('point-Falcons'))).dx,
        ),
      );
      await score(tester, 'Eagles', 7);
      await tester.tap(find.text('Start Set 2'));
      await tester.pumpAndSettle();
      await score(tester, 'Eagles', 10);
      await tester.tap(find.text('Finish match'));
      await tester.pumpAndSettle();
      final match = repository.matches.single;
      expect(match.tosses.single.winner, 'Falcons');
      expect(match.tosses.single.choice, 'Court side');
      expect(match.tosses.single.teamAStartsLeft, isFalse);
      expect(match.sets.first.teamATimeouts, ['3–0']);
      expect(match.sets.first.teamAScore, 10);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'stopped match requires reason, saves partial score and skips rankings',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = MemoryMatches();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LiveMatchScreen(
            teamA: 'Eagles',
            teamB: 'Falcons',
            bestOf: 3,
            pointsPerSet: 25,
            firstServer: 'Eagles',
            teamAStartsLeft: true,
            repository: repository,
          ),
        ),
      );
      await score(tester, 'Eagles', 3);
      await tester.ensureVisible(find.text('Stop match'));
      await tester.tap(find.text('Stop match'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stop & save match'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a reason.'), findsOneWidget);
      expect(repository.matches, isEmpty);
      await tester.enterText(find.byType(TextField), 'Heavy rain');
      await tester.tap(find.text('Stop & save match'));
      await tester.pumpAndSettle();
      final saved = repository.matches.single;
      expect(saved.isStopped, isTrue);
      expect(saved.stopReason, 'Heavy rain');
      expect(saved.unfinishedSet!.teamAScore, 3);
      expect(saved.winner, isEmpty);
      expect(calculateStandings([], [saved]), isEmpty);
      final restored = VolleyballMatch.fromJson(saved.toJson());
      expect(restored.stopReason, 'Heavy rain');
      expect(restored.isStopped, isTrue);
      expect(find.text('Match stopped'), findsOneWidget);
      expect(find.text('Match stopped · No result'), findsOneWidget);
      expect(find.text('Reason: Heavy rain'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final leader in ['Eagles', 'Falcons']) {
    testWidgets(
      '15-point final swaps entire panels when $leader reaches eight',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LiveMatchScreen(
              teamA: 'Eagles',
              teamB: 'Falcons',
              bestOf: 3,
              pointsPerSet: 15,
              firstServer: 'Eagles',
              teamAStartsLeft: true,
              repository: MemoryMatches(),
            ),
          ),
        );
        await score(tester, 'Eagles', 15);
        await tester.tap(find.text('Start Set 2'));
        await tester.pumpAndSettle();
        await score(tester, 'Falcons', 15);
        await tester.tap(find.text('Start Set 3'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue to toss'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Start deciding set'));
        await tester.tap(find.text('Start deciding set'));
        await tester.pumpAndSettle();
        final other = leader == 'Eagles' ? 'Falcons' : 'Eagles';
        await score(tester, leader, 7);
        await score(tester, other, 6);
        final a = find.byKey(const ValueKey('court-panel-Eagles'));
        final b = find.byKey(const ValueKey('court-panel-Falcons'));
        expect(tester.getCenter(a).dx, lessThan(tester.getCenter(b).dx));
        await score(tester, leader, 1);
        expect(tester.getCenter(a).dx, greaterThan(tester.getCenter(b).dx));
        expect(
          find.descendant(of: a, matching: find.text('RIGHT COURT')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: b, matching: find.text('LEFT COURT')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(ValueKey('court-panel-$leader')),
            matching: find.text('8'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(ValueKey('court-panel-$other')),
            matching: find.text('6'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: a,
            matching: find.byKey(const ValueKey('point-Eagles')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: b,
            matching: find.byKey(const ValueKey('timeout-Falcons')),
          ),
          findsOneWidget,
        );
        await score(tester, other, 2);
        // Both teams reaching eight must not cause a second swap.
        expect(tester.getCenter(a).dx, greaterThan(tester.getCenter(b).dx));
        expect(tester.takeException(), isNull);
      },
    );
  }
  test('final set targets and court change thresholds', () {
    for (final normal in [20, 25]) {
      expect(VolleyballRules.finalSetTarget(5, normal), 15);
    }
    expect(VolleyballRules.finalSetTarget(5, 10), 10);
    expect(VolleyballRules.finalSetTarget(5, 15), 15);
    expect(VolleyballRules.finalSetTarget(3, 25), 25);
    expect(VolleyballRules.finalSetTarget(3, 25, selectedTarget: 10), 10);
    for (final entry in {10: 5, 15: 8, 20: 10, 25: 13}.entries) {
      expect(VolleyballRules.finalCourtSwitchPoint(entry.key), entry.value);
    }
  });
  testWidgets(
    'two consecutive timeouts at 10–1; third blocked; reset next set',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LiveMatchScreen(
            teamA: 'Eagles',
            teamB: 'Falcons',
            bestOf: 3,
            pointsPerSet: 25,
            firstServer: 'Eagles',
            teamAStartsLeft: true,
            repository: MemoryMatches(),
          ),
        ),
      );
      await score(tester, 'Eagles', 10);
      await score(tester, 'Falcons', 1);
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(
          find.byKey(const ValueKey('timeout-Eagles')),
        );
        await tester.tap(find.byKey(const ValueKey('timeout-Eagles')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Eagles 10 — 1 Falcons'), findsOneWidget);
        await tester.tap(find.text('Record time-out'));
        await tester.pumpAndSettle();
      }
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('timeout-Eagles')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('timeout-Falcons')),
            )
            .onPressed,
        isNotNull,
      );
      await score(tester, 'Eagles', 15);
      await tester.tap(find.text('Start Set 2'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('timeout-Eagles')),
            )
            .onPressed,
        isNotNull,
      );
      expect(find.text('Time-out 0/2'), findsNWidgets(2));
      expect(find.text('Time-outs: Eagles 2/2 · Falcons 0/2'), findsOneWidget);
    },
  );
  testWidgets('best of three keeps normal target and requires toss', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LiveMatchScreen(
          teamA: 'Eagles',
          teamB: 'Falcons',
          bestOf: 3,
          pointsPerSet: 20,
          firstServer: 'Eagles',
          teamAStartsLeft: true,
          repository: MemoryMatches(),
        ),
      ),
    );
    await score(tester, 'Eagles', 20);
    await tester.tap(find.text('Start Set 2'));
    await tester.pumpAndSettle();
    await score(tester, 'Falcons', 20);
    await tester.tap(find.text('Start Set 3'));
    await tester.pumpAndSettle();
    expect(find.text('Set 3 setup'), findsOneWidget);
    await tester.tap(find.text('Continue to toss'));
    await tester.pumpAndSettle();
    expect(find.text('Deciding-set toss'), findsOneWidget);
    await tester.tap(find.text('Rankings'));
    await tester.pumpAndSettle();
    expect(find.text('Discard setup'), findsNothing);
    expect(find.text('Return to live match'), findsOneWidget);
    expect(find.text('Browse & keep setup'), findsNothing);
    expect(find.text('Save setup & leave'), findsNothing);
    await tester.tap(find.text('Keep setting up'));
    await tester.pumpAndSettle();
    expect(find.text('Deciding-set toss'), findsOneWidget);
    await tester.ensureVisible(find.text('Start deciding set'));
    await tester.tap(find.text('Start deciding set'));
    await tester.pumpAndSettle();
    expect(find.text('SET 3 OF 3 · TARGET 20 · WIN BY 2'), findsOneWidget);
    expect(find.text('Set 3 toss'), findsOneWidget);
    expect(find.text('Set 1'), findsOneWidget);
    expect(find.text('Winner: Eagles'), findsWidgets);
    expect(find.text('Set 2'), findsOneWidget);
    expect(find.text('Winner: Falcons'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ten-point fifth set swaps at five and undo restores courts', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LiveMatchScreen(
          teamA: 'Eagles',
          teamB: 'Falcons',
          bestOf: 5,
          pointsPerSet: 10,
          firstServer: 'Eagles',
          teamAStartsLeft: true,
          repository: MemoryMatches(),
        ),
      ),
    );
    for (var set = 1; set <= 4; set++) {
      await score(tester, set.isOdd ? 'Eagles' : 'Falcons', 10);
      await tester.tap(find.text('Start Set ${set + 1}'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Deciding-set toss'), findsOneWidget);
    await tester.ensureVisible(find.text('Start deciding set'));
    await tester.tap(find.text('Start deciding set'));
    await tester.pumpAndSettle();
    expect(find.text('SET 5 OF 5 · TARGET 10 · WIN BY 2'), findsOneWidget);
    expect(find.text('Set 5 toss'), findsOneWidget);
    await score(tester, 'Eagles', 4);
    expect(
      tester.getCenter(find.byKey(const ValueKey('point-Eagles'))).dx,
      lessThan(
        tester.getCenter(find.byKey(const ValueKey('point-Falcons'))).dx,
      ),
    );
    await score(tester, 'Eagles', 1);
    expect(
      tester.getCenter(find.byKey(const ValueKey('point-Eagles'))).dx,
      greaterThan(
        tester.getCenter(find.byKey(const ValueKey('point-Falcons'))).dx,
      ),
    );
    await tester.ensureVisible(find.text('Undo last point'));
    await tester.tap(find.text('Undo last point'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byKey(const ValueKey('point-Eagles'))).dx,
      lessThan(
        tester.getCenter(find.byKey(const ValueKey('point-Falcons'))).dx,
      ),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('cancel winning point, swap courts, save failure and retry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = MemoryMatches();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LiveMatchScreen(
          teamA: 'Eagles',
          teamB: 'Falcons',
          bestOf: 3,
          pointsPerSet: 10,
          firstServer: 'Eagles',
          teamAStartsLeft: true,
          tossWinner: 'Falcons',
          tossChoice: 'Receive',
          repository: repository,
        ),
      ),
    );
    expect(find.text('Toss winner: Falcons'), findsOneWidget);
    await score(tester, 'Eagles', 10);
    await tester.tap(find.byTooltip('Close and undo last point'));
    await tester.pumpAndSettle();
    expect(find.text('9'), findsOneWidget);
    expect(find.text('Set complete'), findsNothing);
    await score(tester, 'Eagles', 1);
    await tester.tap(find.text('Start Set 2'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byKey(const ValueKey('point-Falcons'))).dx,
      lessThan(tester.getCenter(find.byKey(const ValueKey('point-Eagles'))).dx),
    );
    expect(find.text('SET 2 OF 3 · TARGET 10 · WIN BY 2'), findsOneWidget);
    repository.failSave = true;
    await score(tester, 'Eagles', 10);
    await tester.tap(find.text('Finish match'));
    await tester.pumpAndSettle();
    expect(find.text('Retry save'), findsOneWidget);
    expect(repository.matches, isEmpty);
    repository.failSave = false;
    await tester.ensureVisible(find.text('Retry save'));
    await tester.tap(find.text('Retry save'));
    await tester.pumpAndSettle();
    expect(find.text('Match complete'), findsOneWidget);
    expect(repository.matches.single.sets.length, 2);
    expect(repository.matches.single.teamASetsWon, 2);
    expect(tester.takeException(), isNull);
  });
}
