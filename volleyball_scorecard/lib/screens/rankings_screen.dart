import 'package:flutter/material.dart';
import '../data/match_repository.dart';
import '../data/team_repository.dart';
import '../logic/team_standings.dart';
import '../widgets/liquid_glass_panel.dart';
import '../widgets/search_sort_bar.dart';
import '../theme/app_theme.dart';
import 'past_matches_screen.dart';

class RankingsScreen extends StatefulWidget {
  const RankingsScreen({super.key});
  @override
  State<RankingsScreen> createState() => _RankingsScreenState();
}

class _RankingsScreenState extends State<RankingsScreen> {
  late Future<List<TeamStanding>> _standings;
  String _query = '', _sort = 'Ranking';
  String _filter = 'All teams';
  @override
  void initState() {
    super.initState();
    _standings = _load();
    MatchRepository.changes.addListener(_refresh);
  }

  Future<List<TeamStanding>> _load() async => calculateStandings(
    await TeamRepository().getAll(),
    await MatchRepository().getAll(),
  );
  void _refresh() {
    if (mounted) {
      setState(() {
        _standings = _load();
      });
    }
  }

  @override
  void dispose() {
    MatchRepository.changes.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rankings',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ranked by wins, set difference, then point difference.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          SearchSortBar(
            hint: 'Search teams',
            selected: _sort,
            options: const ['Ranking', 'Name A–Z', 'Most played'],
            filter: _filter,
            filters: const ['All teams', 'Played matches', 'Unplayed teams'],
            onFilter: (value) => setState(() => _filter = value),
            onSearch: (v) => setState(() => _query = v.toLowerCase().trim()),
            onSort: (v) => setState(() => _sort = v),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: FutureBuilder<List<TeamStanding>>(
              future: _standings,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: _refresh,
                      child: const Text('Could not load rankings. Retry'),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows = snapshot.data!
                    .where(
                      (s) =>
                          _filter == 'All teams' ||
                          (_filter == 'Played matches'
                              ? s.played > 0
                              : s.played == 0),
                    )
                    .where((s) => s.name.toLowerCase().contains(_query))
                    .toList();
                if (_sort == 'Name A–Z') {
                  rows.sort(
                    (a, b) =>
                        a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                  );
                } else if (_sort == 'Most played') {
                  rows.sort((a, b) {
                    final c = b.played.compareTo(a.played);
                    return c == 0 ? a.rank.compareTo(b.rank) : c;
                  });
                }
                if (rows.isEmpty) {
                  return const Center(child: Text('No matching teams.'));
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    return LiquidGlassPanel(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PastMatchesScreen(
                              standalone: true,
                              teamName: row.name,
                            ),
                          ),
                        ),
                        leading: Text(
                          '#${row.rank}',
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                          ),
                        ),
                        title: Text(
                          row.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${row.played} played · ${row.wins} wins · ${row.losses} losses\n'
                            'Sets ${row.setsFor}–${row.setsAgainst} · Points ${row.pointsFor}–${row.pointsAgainst}',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
