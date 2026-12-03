import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/app/app_shell.dart';
import 'package:volleyball_scorecard/data/backup_repository.dart';
import 'package:volleyball_scorecard/data/team_repository.dart';
import 'package:volleyball_scorecard/data/tournament_repository.dart';
import 'package:volleyball_scorecard/logic/fixture_generator.dart';
import 'package:volleyball_scorecard/logic/live_match_session.dart';
import 'package:volleyball_scorecard/models/tournament.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/screens/tournament/create_tournament_screen.dart';
import 'package:volleyball_scorecard/screens/tournament/tournament_draw_screen.dart';

Tournament sample(int count) => Tournament(
  id: 'cup',
  name: 'Winter Cup',
  createdAt: DateTime(2026, 12, 3),
  randomDraw: false,
  slots: List.generate(count, (i) => TournamentSlot('s$i')),
);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    LiveMatchSession.score.value = null;
    LiveMatchSession.tossOpen.value = false;
  });

  test(
    'all team counts 2–64 produce a complete knockout with no lost slots',
    () {
      for (var n = 2; n <= 64; n++) {
        final t = sample(n);
        final rounds = knockoutDraw(t);
        final matches = rounds.expand((r) => r).toList();
        expect(
          matches.where((m) => !m.isBye).length,
          n - 1,
          reason: '$n teams',
        );
        expect(rounds.last.length, 1);
        expect(
          matches.where((m) => !m.isBye).map((m) => m.number),
          List.generate(n - 1, (i) => i + 1),
        );
        final openingSlots = rounds.first
            .expand((f) => [f.first.slotId, f.second?.slotId])
            .whereType<String>()
            .toList();
        expect(openingSlots.toSet(), t.slots.map((s) => s.id).toSet());
        expect(openingSlots.length, n);
        for (final f in matches) {
          for (final entrant in [f.first, f.second]) {
            if (entrant?.winnerOf != null) {
              final source = matches.singleWhere(
                (m) => m.number == entrant!.winnerOf,
              );
              expect(source.isBye, false);
              expect(source.round, lessThan(f.round));
            }
          }
        }
      }
      expect(slotLabel(25), 'Z');
      expect(slotLabel(26), 'AA');
      expect(slotLabel(63), 'BL');
      expect(
        () => sample(2).copyWith(dates: {'r1m1': DateTime(1800)}).validate(),
        throwsFormatException,
      );
      final t = sample(3).copyWith(
        slots: [
          const TournamentSlot('s0'),
          const TournamentSlot('s1'),
          const TournamentSlot('s2', 'Eagles'),
        ],
      );
      expect(entrantName(t, knockoutDraw(t).last.single.second!), 'Eagles');
    },
  );

  test(
    'draws, assignments and dates survive backup; merge keeps existing IDs',
    () async {
      final repo = TournamentRepository();
      final current = sample(3).copyWith(dates: {'r1m1': DateTime(2027, 1, 2)});
      await repo.save(current);
      final backupRepo = BackupRepository();
      final backup = BackupData.decode((await backupRepo.capture()).encode());
      await repo.replaceAll([]);
      await backupRepo.restore(backup);
      expect((await repo.getAll()).single.dates['r1m1'], DateTime(2027, 1, 2));
      final altered = current.copyWith(dates: {});
      final another = Tournament(
        id: 'other',
        name: 'Other Cup',
        createdAt: DateTime(2027),
        randomDraw: false,
        slots: sample(2).slots,
      );
      final plan = await backupRepo.prepareMerge(
        BackupData(
          [],
          [],
          null,
          DateTime(2027),
          tournaments: [altered, another],
        ),
      );
      expect(plan.addedTournaments, 1);
      expect(plan.keptTournaments, 1);
      await backupRepo.merge(plan);
      expect((await repo.getAll()).length, 2);
      expect(
        (await repo.getAll()).singleWhere((t) => t.id == 'cup').dates,
        isNotEmpty,
      );
      await backupRepo.merge(await backupRepo.prepareMerge(backup));
      expect((await repo.getAll()).length, 2);
    },
  );

  testWidgets(
    'phone creates slots, assigns teams, dates matches and rebuilds after adding a team',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AppShell(key: AppShell.navigationKey, initialIndex: 4),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create tournament'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'City Cup');
      await tester.enterText(find.byType(TextFormField).at(1), '3');
      await tester.enterText(
        find.byKey(const ValueKey('tournament-venue')),
        'City Court',
      );
      await tester.ensureVisible(find.text('A, B, C slots'));
      await tester.tap(find.text('A, B, C slots'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create knockout draw'));
      await tester.tap(find.text('Create knockout draw'));
      await tester.pumpAndSettle();
      expect(find.text('City Cup'), findsOneWidget);
      expect(find.textContaining('3 teams · 1 bye'), findsOneWidget);
      await tester.tap(find.text('A · Assign team'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Eagles');
      await tester.tap(find.text('Save team'));
      await tester.pumpAndSettle();
      expect((await TeamRepository().getAll()).single.name, 'Eagles');
      await tester.scrollUntilVisible(
        find.text('Add date (optional)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Add date (optional)').first),
        alignment: 0.4,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add date (optional)').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save date'));
      await tester.pumpAndSettle();
      expect((await TournamentRepository().getAll()).single.dates.length, 1);
      await tester.scrollUntilVisible(
        find.text('Add team'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Add team')),
        alignment: 0.2,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add team'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('all match dates are cleared'),
        findsOneWidget,
      );
      await tester.tap(find.text('Add & update draw'));
      await tester.pumpAndSettle();
      final saved = (await TournamentRepository().getAll()).single;
      expect(saved.slots.length, 4);
      expect(saved.slots.first.name, 'Eagles');
      expect(saved.dates, isEmpty);
      expect(
        find.textContaining('4 teams · 0 byes'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'random draw requires unique named teams and persists its order',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AppShell(key: AppShell.navigationKey, initialIndex: 4),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create tournament'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Random Cup');
      await tester.enterText(find.byType(TextFormField).at(1), '2');
      await tester.enterText(
        find.byKey(const ValueKey('tournament-venue')),
        'Indoor Court',
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(3), 'Eagles');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(4), ' eagles ');
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('Create knockout draw')),
        alignment: 0.5,
      );
      await tester.tap(find.text('Create knockout draw'));
      await tester.pumpAndSettle();
      expect(
        find.text('Each team must have a different name.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextFormField).at(4), 'Falcons');
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('Create knockout draw')),
        alignment: 0.5,
      );
      await tester.tap(find.text('Create knockout draw'));
      await tester.pumpAndSettle();
      final stored = (await TournamentRepository().getAll()).single;
      expect(stored.randomDraw, true);
      expect(stored.venue, 'Indoor Court');
      expect(stored.slots.map((s) => s.name).toSet(), {'Eagles', 'Falcons'});
      expect(
        (await TournamentRepository().getAll()).single.slots.map((s) => s.id),
        stored.slots.map((s) => s.id),
      );
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'deleting a team clears its tournament slot without losing the draw',
    () async {
      await TeamRepository().ensureTeams(['Eagles']);
      final team = (await TeamRepository().getAll()).single;
      final tournament = sample(2).copyWith(
        slots: [
          const TournamentSlot('s0', 'Eagles'),
          const TournamentSlot('s1', 'Falcons'),
        ],
        dates: {'r1m1': DateTime(2027)},
      );
      await TournamentRepository().save(tournament);
      await TeamRepository().deleteWithMatches(team);
      final saved = (await TournamentRepository().getAll()).single;
      expect(saved.slots.first.name, isNull);
      expect(saved.slots.last.name, 'Falcons');
      expect(saved.dates, tournament.dates);
    },
  );
  testWidgets(
    'selected teams disappear from other inputs and return when released',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await TeamRepository().ensureTeams(['Eagles', 'Falcons', 'Tigers']);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const CreateTournamentScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(1), '2');
      await tester.pumpAndSettle();
      final first = find.byType(TextFormField).at(3);
      final second = find.byType(TextFormField).at(4);
      await tester.ensureVisible(first);
      await tester.enterText(first, 'Ea');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Eagles'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(second);
      await tester.enterText(second, 'a');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Eagles'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Falcons'), findsOneWidget);
      await tester.ensureVisible(first);
      await tester.enterText(first, 'Tigers');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Tigers'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(second);
      await tester.enterText(second, 'ea');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Eagles'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'slot editing and adding teams hide names reserved by other slots',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await TeamRepository().ensureTeams(['Eagles', 'Falcons', 'Tigers']);
      final tournament = sample(3).copyWith(
        slots: [
          const TournamentSlot('s0', 'Eagles'),
          const TournamentSlot('s1'),
          const TournamentSlot('s2'),
        ],
      );
      await TournamentRepository().save(tournament);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: TournamentDrawScreen(tournament: tournament),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('B · Assign team'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'ea');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Eagles'), findsNothing);
      await tester.enterText(find.byType(TextFormField), ' eAGLes ');
      await tester.tap(find.text('Save team'));
      await tester.pumpAndSettle();
      expect(find.text('This team already has a slot.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add team'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'ea');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Eagles'), findsNothing);
      await tester.enterText(find.byType(TextFormField), 'fal');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Falcons'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
