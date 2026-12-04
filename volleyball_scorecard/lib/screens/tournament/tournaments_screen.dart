import 'package:flutter/material.dart';
import '../../data/tournament_repository.dart';
import '../../models/tournament.dart';
import '../../widgets/liquid_glass_panel.dart';
import '../../theme/app_theme.dart';
import 'create_tournament_screen.dart';
import 'tournament_draw_screen.dart';

class TournamentsScreen extends StatefulWidget {
  const TournamentsScreen({super.key});
  @override
  State<TournamentsScreen> createState() => _TournamentsScreenState();
}

class _TournamentsScreenState extends State<TournamentsScreen> {
  List<Tournament> _items = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    TournamentRepository.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    TournamentRepository.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await TournamentRepository().getAll();
      if (mounted) {
        setState(() {
          _items = items;
          _loading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not load tournaments.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _create() async {
    final tournament = await Navigator.push<Tournament>(
      context,
      MaterialPageRoute(builder: (_) => const CreateTournamentScreen()),
    );
    if (!mounted || tournament == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TournamentDrawScreen(tournament: tournament),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text(
        'Knockout tournaments',
        style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      const LiquidGlassPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Draw planning only',
              style: TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Create draws, assign teams and set dates. Tournament scoring and results are coming in a future version.',
              style: TextStyle(color: AppTheme.textSecondary, height: 1.45),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('Create tournament'),
      ),
      const SizedBox(height: 20),
      if (_loading)
        const Center(child: CircularProgressIndicator())
      else if (_error != null)
        TextButton(onPressed: _load, child: Text('$_error Tap to retry.'))
      else if (_items.isEmpty)
        const LiquidGlassPanel(
          child: Column(
            children: [
              Icon(Icons.emoji_events_outlined, size: 40),
              SizedBox(height: 12),
              Text(
                'Your first knockout starts here',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Draw named teams randomly or assign teams to A, B, C slots.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      for (final t in _items)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: LiquidGlassPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              title: Text(
                t.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Format: Knockout',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${t.slots.length} teams · ${t.randomDraw ? 'Random draw' : 'A, B, C slots'}',
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Venue: ${t.venue.isEmpty ? 'Not set' : t.venue}',
                            style: const TextStyle(color: AppTheme.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TournamentDrawScreen(tournament: t),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
