// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter/material.dart';
import '../app/app_shell.dart';

import '../data/match_repository.dart';
import '../models/volleyball_match.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass_panel.dart';
import '../widgets/match_summary_widgets.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/gradient_background.dart';
import 'final_scorecard_screen.dart';
import '../widgets/search_sort_bar.dart';
import '../data/team_repository.dart';

class PastMatchesScreen extends StatefulWidget {
  final bool standalone;
  final String? teamName;
  const PastMatchesScreen({super.key, this.standalone = false, this.teamName});

  @override
  State<PastMatchesScreen> createState() => _PastMatchesScreenState();
}

class _PastMatchesScreenState extends State<PastMatchesScreen> {
  final _repository = MatchRepository();
  late Future<List<VolleyballMatch>> _matches;
  String _query = '', _sort = 'Newest first';
  String _filter = 'All matches';

  @override
  void initState() {
    super.initState();
    _matches = _repository.getAll();
    MatchRepository.changes.addListener(_reload);
  }

  void _reload() {
    if (mounted) {
      setState(() {
        _matches = _repository.getAll();
      });
    }
  }

  @override
  void dispose() {
    MatchRepository.changes.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.teamName == null
                      ? 'Past Matches'
                      : '${widget.teamName} matches',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: _reload,
                tooltip: 'Refresh matches',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Completed scorecards saved on this device.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 18),
          SearchSortBar(
            hint: 'Search teams, results or dates',
            selected: _sort,
            options: const ['Newest first', 'Oldest first', 'Team A–Z'],
            filter: _filter,
            filters: widget.teamName == null
                ? const [
                    'All matches',
                    'Straight-set wins',
                    'Deciding-set matches',
                    'Stopped matches',
                    'Completed matches',
                  ]
                : const [
                    'All matches',
                    'Wins',
                    'Losses',
                    'Stopped matches',
                    'Completed matches',
                  ],
            onFilter: (value) => setState(() => _filter = value),
            onSearch: (value) =>
                setState(() => _query = value.toLowerCase().trim()),
            onSort: (value) => setState(() => _sort = value),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<List<VolleyballMatch>>(
              future: _matches,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Could not load past matches.'),
                        TextButton(
                          onPressed: () => setState(() {
                            _matches = _repository.getAll();
                          }),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final matches = snapshot.data!.where((m) {
                  final team = widget.teamName;
                  final belongs =
                      team == null ||
                      TeamRepository.normalize(m.teamA) ==
                          TeamRepository.normalize(team) ||
                      TeamRepository.normalize(m.teamB) ==
                          TeamRepository.normalize(team);
                  final text =
                      '${m.teamA} ${m.teamB} ${matchResultLabel(m)} ${m.stopReason ?? ''} ${matchDateLabel(m.completedAt)} ${m.completedAt.toIso8601String()}'
                          .toLowerCase();
                  final won =
                      team != null &&
                      TeamRepository.normalize(m.winner) ==
                          TeamRepository.normalize(team);
                  final filterMatches = switch (_filter) {
                    'Wins' => !m.isStopped && won,
                    'Losses' => !m.isStopped && !won,
                    'Stopped matches' => m.isStopped,
                    'Completed matches' => !m.isStopped,
                    'Straight-set wins' =>
                      !m.isStopped &&
                          (m.teamASetsWon == 0 || m.teamBSetsWon == 0),
                    'Deciding-set matches' =>
                      !m.isStopped && m.sets.length == m.bestOf,
                    _ => true,
                  };
                  return belongs && filterMatches && text.contains(_query);
                }).toList();
                matches.sort(
                  (a, b) => _sort == 'Team A–Z'
                      ? a.teamA.toLowerCase().compareTo(b.teamA.toLowerCase())
                      : _sort == 'Oldest first'
                      ? a.completedAt.compareTo(b.completedAt)
                      : b.completedAt.compareTo(a.completedAt),
                );
                if (matches.isEmpty) {
                  return Center(
                    child: Text(
                      _query.isNotEmpty || _filter != 'All matches'
                          ? 'No matches match your search or filter.'
                          : 'No completed matches yet.',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: matches.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final match = matches[index];
                    return LiquidGlassPanel(
                      borderRadius: 18,
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => FinalScorecardScreen(match: match),
                          ),
                        ),
                        contentPadding: const EdgeInsets.all(18),
                        title: Text(
                          matchResultLabel(match),
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${match.teamA} vs ${match.teamB}',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              if (match.isStopped)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Reason: ${match.stopReason}',
                                    style: const TextStyle(
                                      color: Color(0xFFFFCE91),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                matchDateLabel(match.completedAt),
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'View match summary',
                                style: TextStyle(color: AppTheme.primary),
                              ),
                            ],
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppTheme.textSecondary,
                        ),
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
    if (!widget.standalone) return content;
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBrandHeader(onBack: () => Navigator.of(context).maybePop()),
        bottomNavigationBar: const RouteGlassFooter(selectedIndex: 1),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
