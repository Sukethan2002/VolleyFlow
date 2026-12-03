import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/models/volleyball_match.dart';
import 'package:volleyball_scorecard/screens/live_match_screen.dart';
import 'package:volleyball_scorecard/screens/past_matches_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';

void main() {
  testWidgets('finish, persist, open history and reopen saved scorecard', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const LiveMatchScreen(
          teamA: 'Eagles',
          teamB: 'Falcons',
          bestOf: 3,
          pointsPerSet: 10,
          firstServer: 'Eagles',
          teamAStartsLeft: true,
          tossWinner: 'Falcons',
          tossChoice: 'Receive',
        ),
      ),
    );
    for (var set = 1; set <= 2; set++) {
      for (var point = 0; point < 10; point++) {
        final button = find.byKey(const ValueKey('point-Eagles'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(set == 1 ? 'Start Set 2' : 'Finish match'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Saved in Past Matches'), findsOneWidget);
    final saved = await MatchRepository().getAll();
    expect(saved.length, 1);
    expect(saved.single.teamASetsWon, 2);
    expect(saved.single.tosses.single.winner, 'Falcons');
    await tester.ensureVisible(find.text('View Past Matches'));
    await tester.tap(find.text('View Past Matches'));
    await tester.pumpAndSettle();
    expect(find.text('Eagles won the match 2–0'), findsOneWidget);
    await tester.tap(find.text('View match summary'));
    await tester.pumpAndSettle();
    expect(find.text('Set-by-set summary'), findsOneWidget);
    expect(find.text('Saved in Past Matches'), findsNothing);
    expect(find.text('Set 1 · Toss winner: Falcons'), findsOneWidget);
    expect(find.text('Set 1'), findsOneWidget);
    expect(find.text('Set 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('open history refreshes when another repository saves', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final repository = MatchRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const PastMatchesScreen(standalone: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No completed matches yet.'), findsOneWidget);
    expect(await repository.getAll(), isEmpty);
    await repository.save(
      VolleyballMatch.fromJson({
        'id': 'history-refresh',
        'teamA': 'Eagles',
        'teamB': 'Falcons',
        'bestOf': 3,
        'pointsPerSet': 25,
        'completedAt': '2026-12-03T12:00:00',
        'winner': 'Eagles',
        'sets': [
          for (var i = 1; i <= 2; i++)
            {
              'setNumber': i,
              'teamAScore': 25,
              'teamBScore': 20,
              'targetPoints': 25,
              'firstServer': 'Eagles',
              'teamAStartsLeft': i == 1,
            },
        ],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Eagles won the match 2–0'), findsOneWidget);
    expect(find.text('No completed matches yet.'), findsNothing);
  });
}
