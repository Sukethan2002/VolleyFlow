import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/data/backup_repository.dart';
import 'package:volleyball_scorecard/data/tournament_repository.dart';
import 'package:volleyball_scorecard/models/tournament.dart';
import 'package:volleyball_scorecard/screens/tournament/tournament_draw_screen.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/tournament_bracket_tree.dart';

Tournament cup(int teams) => Tournament(
  id: 'tree',
  name: 'Tree Cup',
  venue: 'City Court',
  createdAt: DateTime(2026, 12, 3),
  randomDraw: false,
  slots: List.generate(teams, (i) => TournamentSlot('s$i', 'Team ${i + 1}')),
);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  testWidgets(
    'phone bracket follows left-to-right rounds, schedules and pans to final',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: TournamentBracketTree(
                tournament: cup(5),
                onSchedule: (f) => selected = f.id,
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getTopLeft(find.text('Match 1')).dx,
        lessThan(tester.getTopLeft(find.text('Final')).dx),
      );
      expect(find.text('Bye · Advances automatically'), findsNWidgets(3));
      await tester.tap(find.text('Add date').first);
      await tester.pumpAndSettle();
      expect(selected, 'r1m1');
      final viewer = find.byKey(const ValueKey('bracket-tree-viewer'));
      await tester.drag(viewer, const Offset(-500, 0));
      await tester.pumpAndSettle();
      final finalX = tester.getCenter(find.text('Final')).dx;
      expect(finalX, greaterThan(0));
      expect(finalX, lessThan(390));
      await tester.tap(find.byTooltip('Reset bracket view'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Match 1')).dx, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('view toggle and venue editing preserve dates and backup data', (
    tester,
  ) async {
    final tournament = cup(4).copyWith(dates: {'r1m1': DateTime(2027, 1, 3)});
    await TournamentRepository().save(tournament);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: TournamentDrawScreen(tournament: tournament),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('City Court'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit tournament venue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'North Sports Hall');
    await tester.tap(find.text('Save venue'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bracket tree'));
    await tester.tap(find.text('Bracket tree'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bracket-tree-viewer')), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Matches'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Matches'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bracket-tree-viewer')), findsNothing);
    final data = BackupData.decode(
      (await BackupRepository().capture()).encode(),
    );
    expect(data.tournaments.single.venue, 'North Sports Hall');
    expect(data.tournaments.single.dates, tournament.dates);
    final legacy = tournament.toJson()..remove('venue');
    expect(Tournament.fromJson(legacy).venue, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
