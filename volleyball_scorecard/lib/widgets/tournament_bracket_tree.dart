import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../logic/fixture_generator.dart';
import '../models/fixture.dart';
import '../models/tournament.dart';
import '../theme/app_theme.dart';
import 'liquid_glass_panel.dart';

class TournamentBracketTree extends StatefulWidget {
  final Tournament tournament;
  final ValueChanged<Fixture>? onSchedule;
  const TournamentBracketTree({
    super.key,
    required this.tournament,
    this.onSchedule,
  });
  @override
  State<TournamentBracketTree> createState() => _TournamentBracketTreeState();
}

class _TournamentBracketTreeState extends State<TournamentBracketTree> {
  final _transform = TransformationController();
  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rounds = knockoutDraw(widget.tournament);
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final width = 240.0 * scale, height = 136.0 * scale;
    final gap = 48.0 * scale, step = height + 28 * scale;
    final header = 48.0 * scale;
    final treeSize = Size(
      rounds.length * (width + gap) - gap,
      header + rounds.first.length * step,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Drag to follow rounds → · Pinch to zoom',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ),
            IconButton(
              tooltip: 'Reset bracket view',
              onPressed: () => _transform.value = Matrix4.identity(),
              icon: const Icon(Icons.center_focus_strong),
            ),
          ],
        ),
        SizedBox(
          height: MediaQuery.sizeOf(context).height.clamp(360, 600) * 0.7,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: InteractiveViewer(
              key: const ValueKey('bracket-tree-viewer'),
              transformationController: _transform,
              constrained: false,
              alignment: Alignment.topLeft,
              minScale: 0.25,
              maxScale: 2.5,
              boundaryMargin: const EdgeInsets.all(40),
              child: SizedBox(
                width: treeSize.width,
                height: treeSize.height,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _BracketConnections(
                          rounds,
                          width,
                          gap,
                          step,
                          header,
                        ),
                      ),
                    ),
                    for (var r = 0; r < rounds.length; r++) ...[
                      Positioned(
                        left: r * (width + gap),
                        top: 8,
                        width: width,
                        child: Text(
                          r == rounds.length - 1
                              ? 'Final'
                              : rounds[r].length == 2
                              ? 'Semifinals'
                              : rounds[r].length == 4
                              ? 'Quarterfinals'
                              : 'Round ${r + 1}',
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      for (var i = 0; i < rounds[r].length; i++)
                        Positioned(
                          left: r * (width + gap),
                          top:
                              header +
                              (i + 0.5) * step * math.pow(2, r) -
                              height / 2,
                          width: width,
                          height: height,
                          child: _match(context, rounds[r][i]),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _match(BuildContext context, Fixture fixture) {
    final date = widget.tournament.dates[fixture.id];
    return LiquidGlassPanel(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fixture.isBye
                ? 'Bye · Advances automatically'
                : 'Match ${fixture.number}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.primary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          _entrant(entrantName(widget.tournament, fixture.first)),
          if (!fixture.isBye) ...[
            const SizedBox(height: 4),
            _entrant(entrantName(widget.tournament, fixture.second!)),
            const Spacer(),
            SizedBox(
              height: 30,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: widget.onSchedule == null
                    ? null
                    : () => widget.onSchedule!(fixture),
                icon: const Icon(Icons.calendar_month_outlined, size: 16),
                label: Text(
                  date == null
                      ? 'Add date'
                      : MaterialLocalizations.of(
                          context,
                        ).formatMediumDate(date),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _entrant(String text) => Tooltip(
    message: text,
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
  );
}

class _BracketConnections extends CustomPainter {
  final List<List<Fixture>> rounds;
  final double cardWidth, gap, step, header;
  _BracketConnections(
    this.rounds,
    this.cardWidth,
    this.gap,
    this.step,
    this.header,
  );
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.6)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (var r = 0; r < rounds.length - 1; r++) {
      for (var i = 0; i < rounds[r].length; i++) {
        final x = r * (cardWidth + gap) + cardWidth;
        final y = header + (i + 0.5) * step * math.pow(2, r);
        final nextY = header + (i ~/ 2 + 0.5) * step * math.pow(2, r + 1);
        canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + gap / 2, y)
            ..lineTo(x + gap / 2, nextY)
            ..lineTo(x + gap, nextY),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BracketConnections old) =>
      old.rounds != rounds ||
      old.cardWidth != cardWidth ||
      old.gap != gap ||
      old.step != step ||
      old.header != header;
}
