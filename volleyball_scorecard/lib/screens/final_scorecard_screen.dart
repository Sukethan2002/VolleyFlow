import 'package:flutter/material.dart';
import '../app/app_shell.dart';

import '../models/volleyball_match.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/gradient_background.dart';
import '../widgets/match_summary_widgets.dart';
import '../widgets/liquid_glass_panel.dart';
import '../theme/app_theme.dart';
import 'past_matches_screen.dart';

class FinalScorecardScreen extends StatelessWidget {
  final VolleyballMatch match;
  final bool justCompleted;
  const FinalScorecardScreen({
    super.key,
    required this.match,
    this.justCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBrandHeader(onBack: () => Navigator.of(context).maybePop()),
        bottomNavigationBar: const RouteGlassFooter(selectedIndex: 1),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.isStopped ? 'Match stopped' : 'Match complete',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),
                    MatchResultCard(match: match),
                    if (justCompleted) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Saved in Past Matches')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PastMatchesScreen(standalone: true),
                                ),
                              ),
                          icon: const Icon(Icons.history),
                          label: const Text('View Past Matches'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    const Text(
                      'Match activities',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (match.tosses.isEmpty)
                      const LiquidGlassPanel(
                        child: Text(
                          'Toss details were not recorded for this match.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    ...match.tosses.map(
                      (toss) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LiquidGlassPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Set ${toss.setNumber} · Toss winner: ${toss.winner}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text('Choice: ${toss.choice}'),
                              Text('First serve: ${toss.firstServer}'),
                              const SizedBox(height: 6),
                              Text(
                                'Left: ${toss.teamAStartsLeft ? match.teamA : match.teamB}\n'
                                'Right: ${toss.teamAStartsLeft ? match.teamB : match.teamA}',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (match.decidingTossSkipped == true)
                      Text(
                        'Set ${match.bestOf}: No new toss; sides and first serve alternated.',
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    const SizedBox(height: 24),
                    const Text(
                      'Set-by-set summary',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...match.sets.map(
                      (set) => Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: SetScoreCard(
                          score: set,
                          teamA: match.teamA,
                          teamB: match.teamB,
                        ),
                      ),
                    ),
                    if (match.unfinishedSet != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: SetScoreCard(
                          score: match.unfinishedSet!,
                          teamA: match.teamA,
                          teamB: match.teamB,
                          unfinished: true,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
