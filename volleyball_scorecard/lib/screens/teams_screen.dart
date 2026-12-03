import 'package:flutter/material.dart';

import '../data/team_repository.dart';
import '../models/team.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass_panel.dart';
import '../widgets/search_sort_bar.dart';
import 'past_matches_screen.dart';
import '../widgets/glass_match_dialog.dart';
import '../data/match_repository.dart';

class TeamsScreen extends StatefulWidget {
  const TeamsScreen({super.key});

  @override
  State<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends State<TeamsScreen> {
  final _teamNameController = TextEditingController();
  final _repository = TeamRepository();
  List<Team> _teams = [];
  bool _isLoading = true;
  String _query = '', _sort = 'Name A–Z';
  String? _error;
  bool _deleting = false;
  String _filter = 'All teams';
  final Map<String, int> _matchCounts = {};

  @override
  void initState() {
    super.initState();
    MatchRepository.changes.addListener(_loadTeams);
    _loadTeams();
  }

  @override
  void dispose() {
    MatchRepository.changes.removeListener(_loadTeams);
    _teamNameController.dispose();
    super.dispose();
  }

  Future<void> _loadTeams() async {
    List<Team> teams;
    try {
      teams = await _repository.includeMatchTeams();
      final matches = await MatchRepository().getAll();
      _matchCounts.clear();
      for (final match in matches) {
        for (final name in [match.teamA, match.teamB]) {
          final key = TeamRepository.normalize(name);
          _matchCounts[key] = (_matchCounts[key] ?? 0) + 1;
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load teams.';
        _isLoading = false;
      });
      return;
    }
    if (!mounted) return;

    setState(() {
      _teams = teams;
      _isLoading = false;
    });
  }

  Future<void> _addTeam() async {
    final name = _teamNameController.text.trim();
    if (name.isEmpty) return;

    final alreadyExists = _teams.any(
      (team) => team.name.toLowerCase() == name.toLowerCase(),
    );
    if (alreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This team already exists.')),
      );
      return;
    }

    final team = Team(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      createdAt: DateTime.now(),
    );
    final updatedTeams = [..._teams, team]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    setState(() => _teams = updatedTeams);
    _teamNameController.clear();
    await _repository.saveAll(updatedTeams);
  }

  Future<void> _deleteTeam(Team team) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    try {
      final count = await _repository.relatedMatchCount(team);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: Text('Delete ${team.name}?'),
          content: Text(
            'This will permanently delete this team and all $count '
            'completed matches involving it, including their scorecards and time-outs. '
            'Those results will also be removed from other teams’ histories and rankings. '
            'Any saved match draft involving this team will also be deleted. '
            'Its tournament slots will become unassigned; draws and dates stay saved. '
            'This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB62C49),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete team and matches'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await _repository.deleteWithMatches(team);
      await _loadTeams();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${team.name} and its matches were permanently deleted.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Deletion failed. Please reload and try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teams = _teams
        .where(
          (t) =>
              _filter == 'All teams' ||
              (_filter == 'With matches'
                  ? (_matchCounts[TeamRepository.normalize(t.name)] ?? 0) > 0
                  : (_matchCounts[TeamRepository.normalize(t.name)] ?? 0) == 0),
        )
        .where((t) => t.name.toLowerCase().contains(_query))
        .toList();
    teams.sort(
      (a, b) => _sort == 'Newest added'
          ? b.createdAt.compareTo(a.createdAt)
          : _sort == 'Name Z–A'
          ? b.name.toLowerCase().compareTo(a.name.toLowerCase())
          : a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Teams',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add teams once and use them in matches and tournaments.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 22),
          LiquidGlassPanel(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _teamNameController,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (_) => _addTeam(),
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Enter team name',
                      hintStyle: const TextStyle(color: AppTheme.textSecondary),
                      border: InputBorder.none,
                      prefixIcon: const Icon(
                        Icons.groups_outlined,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ),
                IconButton.filled(
                  onPressed: _addTeam,
                  icon: const Icon(Icons.add),
                  tooltip: 'Add team',
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: const Color(0xFF041529),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SearchSortBar(
            hint: 'Search teams',
            selected: _sort,
            options: const ['Name A–Z', 'Name Z–A', 'Newest added'],
            filter: _filter,
            filters: const ['All teams', 'With matches', 'No matches'],
            onFilter: (value) => setState(() => _filter = value),
            onSearch: (value) =>
                setState(() => _query = value.toLowerCase().trim()),
            onSort: (value) => setState(() => _sort = value),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : teams.isEmpty
                ? const _EmptyTeams()
                : ListView.separated(
                    itemCount: teams.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final team = teams[index];
                      return LiquidGlassPanel(
                        borderRadius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PastMatchesScreen(
                                standalone: true,
                                teamName: team.name,
                              ),
                            ),
                          ),
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: Color(0x332AA7E8),
                            foregroundColor: AppTheme.primary,
                            child: Icon(Icons.shield_outlined),
                          ),
                          title: Text(
                            team.name,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'View dated match history',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                          trailing: IconButton(
                            onPressed: _deleting
                                ? null
                                : () => _deleteTeam(team),
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Delete team',
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTeams extends StatelessWidget {
  const _EmptyTeams();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LiquidGlassPanel(
        child: const Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.groups_outlined, size: 52, color: AppTheme.primary),
              SizedBox(height: 12),
              Text(
                'No teams yet',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Add your first team above.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
