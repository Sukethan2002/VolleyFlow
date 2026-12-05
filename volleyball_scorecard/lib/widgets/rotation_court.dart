import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shared aligned headers keep team names above their toss-assigned court.
class RotationTeamsHeader extends StatelessWidget {
  final String teamA, teamB;
  final bool aOnLeft;
  const RotationTeamsHeader({
    super.key,
    required this.teamA,
    required this.teamB,
    required this.aOnLeft,
  });
  Widget _team(String name, String side, String key) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          side,
          style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 5),
        Text(
          name,
          key: ValueKey(key),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _team(aOnLeft ? teamA : teamB, 'LEFT COURT', 'rotation-left-team'),
      const SizedBox(width: 21),
      _team(aOnLeft ? teamB : teamA, 'RIGHT COURT', 'rotation-right-team'),
    ],
  );
}

class RotationCourt extends StatelessWidget {
  final String teamA, teamB;
  final List<int> a, b;
  final bool aOnLeft;
  final bool? servingA;
  final Widget Function(bool teamA, int position)? cellBuilder;
  const RotationCourt({
    super.key,
    required this.teamA,
    required this.teamB,
    required this.a,
    required this.b,
    required this.aOnLeft,
    this.servingA,
    this.cellBuilder,
  });

  Widget _cell(bool isA, int p) {
    final numbers = isA ? a : b;
    final serving = p == 0 && servingA == isA;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child:
            cellBuilder?.call(isA, p) ??
            Container(
              key: ValueKey('court-${isA ? 'A' : 'B'}-P${p + 1}'),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
              decoration: BoxDecoration(
                color: (serving ? AppTheme.primary : Colors.white).withValues(
                  alpha: 0.12,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: serving ? AppTheme.primary : Colors.white24,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'P${p + 1}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    '#${numbers[p]}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }

  Widget _service(bool isA) => Expanded(
    child: Text(
      servingA == null
          ? 'Service zone'
          : servingA == isA
          ? 'SERVING · #${(isA ? a : b).first == 0 ? '—' : (isA ? a : b).first}'
          : 'Receiving · service zone',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 11,
        color: servingA == isA ? AppTheme.primary : AppTheme.textSecondary,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    const left = [
          [4, 3],
          [5, 2],
          [0, 1],
        ],
        right = [
          [1, 0],
          [2, 5],
          [3, 4],
        ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RotationTeamsHeader(teamA: teamA, teamB: teamB, aOnLeft: aOnLeft),
        const SizedBox(height: 12),
        Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 13,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Center(
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: Text(
                          'NET',
                          style: TextStyle(fontSize: 9, letterSpacing: 2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var row = 0; row < 3; row++) ...[
                  // A shared row aligns all four positions, including validation errors.
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final p in left[row]) _cell(aOnLeft, p),
                        const SizedBox(width: 21),
                        for (final p in right[row]) _cell(!aOnLeft, p),
                      ],
                    ),
                  ),
                  if (row != 2) const SizedBox(height: 8),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _service(aOnLeft),
            const SizedBox(width: 21),
            _service(!aOnLeft),
          ],
        ),
      ],
    );
  }
}

class RotationCourtIcon extends StatelessWidget {
  const RotationCourtIcon({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 26,
    height: 22,
    child: CustomPaint(painter: _CourtPainter()),
  );
}

class _CourtPainter extends CustomPainter {
  const _CourtPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3)),
      paint,
    );
    for (final x in [size.width / 3, size.width / 2, size.width * 2 / 3]) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CourtPainter oldDelegate) => false;
}
