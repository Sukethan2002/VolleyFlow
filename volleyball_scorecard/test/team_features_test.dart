import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:volleyball_scorecard/data/match_repository.dart';
import 'package:volleyball_scorecard/models/volleyball_match.dart';
import 'package:volleyball_scorecard/models/set_score.dart';
import 'package:volleyball_scorecard/logic/team_standings.dart';
import 'package:volleyball_scorecard/screens/past_matches_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/screens/teams_screen.dart';

VolleyballMatch result(String id, String a, String b, DateTime date) =>
    VolleyballMatch(
      id: id,
      teamA: a,
      teamB: b,
      bestOf: 3,
      pointsPerSet: 25,
      completedAt: date,
      winner: a,
      sets: [
        for (var set = 1; set <= 2; set++)
          SetScore(
            setNumber: set,
            teamAScore: 25,
            teamBScore: 15,
            targetPoints: 25,
            firstServer: a,
            teamAStartsLeft: true,
          ),
      ],
    );

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  testWidgets(
    'cancel preserves data; confirmed team deletion removes only related matches',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final teams = TeamRepository();
      await teams.ensureTeams(['Eagles', 'Falcons', 'Lions', 'Bears']);
      final matches = MatchRepository();
      await matches.save(
        result('related', 'Eagles', 'Falcons', DateTime(2026, 12, 1)),
      );
      await matches.save(
        result('unrelated', 'Lions', 'Bears', DateTime(2026, 12, 2)),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: TeamsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final eaglesRow = find.ancestor(
        of: find.text('Eagles'),
        matching: find.byType(ListTile),
      );
      final delete = find.descendant(
        of: eaglesRow,
        matching: find.byTooltip('Delete team'),
      );
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(find.textContaining('all 1 completed matches'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await matches.getAll()).length, 2);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete team and matches'));
      await tester.pumpAndSettle();
      expect((await matches.getAll()).single.id, 'unrelated');
      expect(
        (await teams.getAll()).map((t) => t.name),
        isNot(contains('Eagles')),
      );
      expect(
        (await teams.includeMatchTeams()).map((t) => t.name),
        isNot(contains('Eagles')),
      );
      final rankings = calculateStandings(
        await teams.getAll(),
        await matches.getAll(),
      );
      expect(rankings.first.name, 'Lions');
      expect(rankings.first.wins, 1);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'new match teams deduplicate and old history teams are included',
    () async {
      final repo = TeamRepository();
      await repo.ensureTeams([' Eagles ', 'Falcons']);
      await repo.ensureTeams(['eagles', 'FALCONS']);
      expect((await repo.getAll()).length, 2);
      await MatchRepository().save(
        result('1', 'Tigers', 'Eagles', DateTime(2026, 12, 3)),
      );
      final teams = await repo.includeMatchTeams();
      expect(teams.map((t) => t.name), contains('Tigers'));
      expect(teams.length, 3);
      final rankings = calculateStandings(
        teams,
        await MatchRepository().getAll(),
      );
      expect(rankings.first.name, 'Tigers');
      expect(rankings.first.wins, 1);
      expect(rankings.first.setDifference, 2);
      expect(rankings.first.pointDifference, 20);
    },
  );
  testWidgets('team history filters opponents, searches and sorts by date', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = MatchRepository();
    await repo.save(result('1', 'Eagles', 'Falcons', DateTime(2026, 12, 1)));
    await repo.save(result('2', 'Eagles', 'Tigers', DateTime(2026, 12, 3)));
    await repo.save(result('3', 'Lions', 'Bears', DateTime(2026, 12, 2)));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const PastMatchesScreen(standalone: true, teamName: 'Eagles'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lions vs Bears'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Eagles vs Tigers')).dy,
      lessThan(tester.getTopLeft(find.text('Eagles vs Falcons')).dy),
    );
    await tester.tap(find.byTooltip('Sort: Newest first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest first'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Eagles vs Falcons')).dy,
      lessThan(tester.getTopLeft(find.text('Eagles vs Tigers')).dy),
    );
    await tester.enterText(find.byType(TextField), 'tigers');
    await tester.pumpAndSettle();
    expect(find.text('Eagles vs Tigers'), findsOneWidget);
    expect(find.text('Eagles vs Falcons'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
