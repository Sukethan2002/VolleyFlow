import 'package:flutter/material.dart';

import '../models/set_score.dart';
import '../models/volleyball_match.dart';
import '../theme/app_theme.dart';
import 'liquid_glass_panel.dart';
import 'rotation_court.dart';
import 'rotation_dialogs.dart';

String matchDateLabel(DateTime date) {
  final local = date.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${local.day} ${months[local.month - 1]} ${local.year} · '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String matchResultLabel(VolleyballMatch match) {
  if (match.isStopped) return 'Match stopped · No result';
  final aWon = match.teamASetsWon > match.teamBSetsWon;
  final won = aWon ? match.teamASetsWon : match.teamBSetsWon;
  final lost = aWon ? match.teamBSetsWon : match.teamASetsWon;
  return '${match.winner} won the match $won–$lost';
}

class SetScoreCard extends StatelessWidget {
  final SetScore score;
  final String teamA, teamB;
  final bool unfinished;

  const SetScoreCard({
    super.key,
    required this.score,
    required this.teamA,
    required this.teamB,
    this.unfinished = false,
  });

  @override
  Widget build(BuildContext context) {
    final aWon = score.teamAScore > score.teamBScore;
    return LiquidGlassPanel(
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Set ${score.setNumber}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Text(
                unfinished
                    ? 'Unfinished · No set winner'
                    : 'Winner: ${aWon ? teamA : teamB}',
                style: const TextStyle(
                  color: AppTheme.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ScoreLine(
            team: teamA,
            points: score.teamAScore,
            won: !unfinished && aWon,
          ),
          const SizedBox(height: 10),
          _ScoreLine(
            team: teamB,
            points: score.teamBScore,
            won: !unfinished && !aWon,
          ),
          const SizedBox(height: 12),
          if (score.courtSwitchPoint != null)
            Text(
              'Final-set sides changed when the leader reached ${score.courtSwitchPoint} points.',
              style: const TextStyle(color: AppTheme.primary),
            ),
          Text(
            'Time-outs: $teamA ${score.teamATimeouts.length}/2 · '
            '$teamB ${score.teamBTimeouts.length}/2',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          if (score.teamATimeouts.isNotEmpty)
            Text(
              '$teamA time-outs at: ${score.teamATimeouts.join(', ')}',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
          if (score.teamBTimeouts.isNotEmpty)
            Text(
              '$teamB time-outs at: ${score.teamBTimeouts.join(', ')}',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
          if (score.rotation != null)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Lineups and substitutions',
                style: TextStyle(fontSize: 14),
              ),
              children: [
                Text(
                  '$teamA start P1–P6: ${score.rotation!.initialA.map((n) => '#$n').join(', ')}',
                ),
                Text(
                  '$teamB start P1–P6: ${score.rotation!.initialB.map((n) => '#$n').join(', ')}',
                ),
                const SizedBox(height: 12),
                const Text('Positions at end of play'),
                const SizedBox(height: 8),
                RotationCourt(
                  teamA: teamA,
                  teamB: teamB,
                  a: score.rotation!.view.a,
                  b: score.rotation!.view.b,
                  aOnLeft: score.courtSwitchPoint == null
                      ? score.teamAStartsLeft
                      : !score.teamAStartsLeft,
                ),
                for (final change in score.rotation!.changes.take(100))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(rotationChangeLabel(change, teamA, teamB)),
                  ),
                if (score.rotation!.changes.length > 100)
                  const Text(
                    'More changes are retained in your downloaded backup.',
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ScoreLine extends StatelessWidget {
  final String team;
  final int points;
  final bool won;

  const _ScoreLine({
    required this.team,
    required this.points,
    required this.won,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          won ? Icons.check_circle : Icons.circle_outlined,
          size: 16,
          color: won ? AppTheme.secondary : AppTheme.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            team,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$points',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: won ? AppTheme.textPrimary : AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class MatchResultCard extends StatelessWidget {
  final VolleyballMatch match;
  const MatchResultCard({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    return LiquidGlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            match.isStopped
                ? Icons.stop_circle_outlined
                : Icons.emoji_events_rounded,
            color: Color(0xFFFFDB76),
            size: 32,
          ),
          const SizedBox(height: 12),
          Text(
            matchResultLabel(match),
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${match.teamA} vs ${match.teamB}',
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
          ),
          if (match.isStopped) ...[
            const SizedBox(height: 10),
            Text(
              'Reason: ${match.stopReason ?? 'Not recorded'}',
              style: const TextStyle(color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Excluded from rankings · No winner awarded',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            matchDateLabel(match.completedAt),
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            'Best of ${match.bestOf} · ${match.sets.length} sets played',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
