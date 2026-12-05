import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/set_rotation.dart';
import '../theme/app_theme.dart';
import 'glass_match_dialog.dart';
import 'keyboard_support.dart';
import 'rotation_court.dart';

Future<bool?> chooseRotation(
  BuildContext context, {
  required String teamA,
  required String teamB,
  required bool aOnLeft,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (dialogContext) => PopScope(
    canPop: false,
    child: GlassMatchDialog(
      title: const Text('Track player rotation?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RotationTeamsHeader(teamA: teamA, teamB: teamB, aOnLeft: aOnLeft),
          const SizedBox(height: 18),
          _RotationChoice(
            title: 'Use rotation',
            description:
                'Add six numbers per team. Track positions, the server and regular substitutions.',
            icon: Icons.sync,
            onTap: () => Navigator.pop(dialogContext, true),
          ),
          const SizedBox(height: 10),
          _RotationChoice(
            title: 'Continue without rotation',
            description: 'Score the match without player numbers.',
            icon: Icons.scoreboard_outlined,
            onTap: () => Navigator.pop(dialogContext, false),
          ),
          const SizedBox(height: 12),
          const Text(
            'Libero replacements and exceptional substitutions are not tracked.',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ],
      ),
      actions: const [],
    ),
  ),
);

class _RotationChoice extends StatelessWidget {
  final String title, description;
  final IconData icon;
  final VoidCallback onTap;
  const _RotationChoice({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.primary.withValues(alpha: 0.07),
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.27)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primary, size: 23),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 18, color: AppTheme.primary),
          ],
        ),
      ),
    ),
  );
}

Future<SetRotation?> setupRotation(
  BuildContext context, {
  required String teamA,
  required String teamB,
  required int set,
  required bool aOnLeft,
  required bool firstServingA,
  List<int>? initialA,
  List<int>? initialB,
}) => showDialog<SetRotation>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _LineupDialog(
    teamA: teamA,
    teamB: teamB,
    set: set,
    aOnLeft: aOnLeft,
    firstServingA: firstServingA,
    initialA: initialA,
    initialB: initialB,
  ),
);

class _LineupDialog extends StatefulWidget {
  final String teamA, teamB;
  final int set;
  final bool aOnLeft, firstServingA;
  final List<int>? initialA, initialB;
  const _LineupDialog({
    required this.teamA,
    required this.teamB,
    required this.set,
    required this.aOnLeft,
    required this.firstServingA,
    this.initialA,
    this.initialB,
  });
  @override
  State<_LineupDialog> createState() => _LineupDialogState();
}

class _LineupDialogState extends State<_LineupDialog> {
  final _form = GlobalKey<FormState>();
  late final List<TextEditingController> _a, _b;
  @override
  void initState() {
    super.initState();
    _a = List.generate(
      6,
      (i) => TextEditingController(text: widget.initialA?[i].toString() ?? ''),
    );
    _b = List.generate(
      6,
      (i) => TextEditingController(text: widget.initialB?[i].toString() ?? ''),
    );
  }

  @override
  void dispose() {
    for (final c in [..._a, ..._b]) {
      c.dispose();
    }
    super.dispose();
  }

  List<int> _numbers(List<TextEditingController> values) =>
      values.map((c) => int.tryParse(c.text) ?? 0).toList();
  @override
  Widget build(BuildContext context) => GlassMatchDialog(
    title: Text('Set ${widget.set} starting lineup'),
    subtitle:
        'Fill all 12 positions. Use six different numbers (1–99) per team. P1 serves first for the serving team.',
    content: Form(
      key: _form,
      child: RotationCourt(
        teamA: widget.teamA,
        teamB: widget.teamB,
        a: _numbers(_a),
        b: _numbers(_b),
        aOnLeft: widget.aOnLeft,
        servingA: widget.firstServingA,
        cellBuilder: (teamA, p) {
          final controllers = teamA ? _a : _b;
          return TextFormField(
            key: ValueKey('lineup-${teamA ? 'A' : 'B'}-${p + 1}'),
            controller: controllers[p],
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            scrollPadding: KeyboardSupport.scrollPadding,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            decoration: InputDecoration(
              labelText: 'P${p + 1}',
              hintText: 'No.',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: (value) {
              final n = int.tryParse(value ?? '');
              if (n == null || !SetRotation.validNumber(n)) return '1–99';
              if (_numbers(controllers).where((v) => v == n).length != 1) {
                return 'Duplicate';
              }
              return null;
            },
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Back'),
      ),
      FilledButton(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.pop(
            context,
            SetRotation(
              initialA: _numbers(_a),
              initialB: _numbers(_b),
              firstServingA: widget.firstServingA,
            ),
          );
        },
        child: const Text('Confirm lineup'),
      ),
    ],
  );
}

enum RotationCommand { substitute, correct, undo }

String rotationChangeLabel(Map<String, dynamic> e, String a, String b) {
  final players = e['players'] as List? ?? [e];
  final changes = players.map((p) => '#${p['from']} to #${p['to']}').join(', ');
  return '${e['a']}–${e['b']} · ${e['team'] == 'A' ? a : b}: $changes '
      '(${e['type'] == 'substitution' ? 'substitution' : 'number corrected'})';
}

Future<RotationCommand?> viewRotation(
  BuildContext context, {
  required String teamA,
  required String teamB,
  required int set,
  required bool aOnLeft,
  required SetRotation rotation,
}) => showDialog<RotationCommand>(
  context: context,
  builder: (dialogContext) => GlassMatchDialog(
    title: Text('Set $set · Rotation'),
    subtitle:
        'Rotation slots, not live player movement. Regular substitutions only; no libero tracking.',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RotationCourt(
          teamA: teamA,
          teamB: teamB,
          a: rotation.view.a,
          b: rotation.view.b,
          aOnLeft: aOnLeft,
          servingA: rotation.view.servingA,
        ),
        const SizedBox(height: 14),
        Text(
          '$teamA: ${rotation.view.substitutionsA}/6 substitutions\n$teamB: ${rotation.view.substitutionsB}/6 substitutions',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
        if (rotation.changes.isNotEmpty)
          ExpansionTile(
            title: const Text('Recent lineup changes'),
            children: rotation.changes.reversed
                .take(20)
                .map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(rotationChangeLabel(e, teamA, teamB)),
                  ),
                )
                .toList(),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: const Text('Close'),
      ),
      if (rotation.canUndoChange)
        TextButton.icon(
          onPressed: () => Navigator.pop(dialogContext, RotationCommand.undo),
          icon: const Icon(Icons.undo, color: Color(0xFFFFA8AC)),
          label: const Text('Undo last lineup change'),
        ),
      OutlinedButton(
        onPressed: () => Navigator.pop(dialogContext, RotationCommand.correct),
        child: const Text('Correct number'),
      ),
      FilledButton(
        onPressed: () =>
            Navigator.pop(dialogContext, RotationCommand.substitute),
        child: const Text('Substitute player'),
      ),
    ],
  ),
);

Future<SetRotation?> changeRotation(
  BuildContext context, {
  required SetRotation rotation,
  required String teamA,
  required String teamB,
  required bool correction,
}) => showDialog<SetRotation>(
  context: context,
  builder: (_) => _ChangeDialog(
    rotation: rotation,
    teamA: teamA,
    teamB: teamB,
    correction: correction,
  ),
);

class _ChangeDialog extends StatefulWidget {
  final SetRotation rotation;
  final String teamA, teamB;
  final bool correction;
  const _ChangeDialog({
    required this.rotation,
    required this.teamA,
    required this.teamB,
    required this.correction,
  });
  @override
  State<_ChangeDialog> createState() => _ChangeDialogState();
}

class _ChangeDialogState extends State<_ChangeDialog> {
  final _number = TextEditingController();
  bool _isA = true;
  late int _out;
  String? _error;
  final List<(int, int)> _players = [];

  SetRotation _result({bool includeInput = true}) {
    final number = int.tryParse(_number.text);
    if (includeInput && (number == null || !SetRotation.validNumber(number))) {
      throw StateError('Enter a number from 1 to 99.');
    }
    return widget.correction
        ? widget.rotation.correctNumber(_isA, _out, number!)
        : widget.rotation.substituteMany(_isA, [
            ..._players,
            if (includeInput) (_out, number!),
          ]);
  }

  void _addPlayer() {
    try {
      _result();
      setState(() {
        _players.add((_out, int.parse(_number.text)));
        _number.clear();
        final numbers = _isA ? widget.rotation.view.a : widget.rotation.view.b;
        _out = numbers.firstWhere(
          (n) => !_players.any((p) => p.$1 == n),
          orElse: () => numbers.first,
        );
        _error = null;
      });
    } catch (error) {
      setState(
        () => _error = error is StateError
            ? error.message
            : 'Check the player numbers.',
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _out = widget.rotation.view.a.first;
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassMatchDialog(
    title: Text(
      widget.correction ? 'Correct jersey number' : 'Substitute player',
    ),
    subtitle: widget.correction
        ? 'Fix a typing mistake for the same player. This is not a substitution.'
        : 'Six per team per set. A starter leaves once and returns once, for the same substitute. Add all changes for this team in one request; another request needs a completed rally. No libero or exceptional substitutions.',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final isA in [true, false])
              ChoiceChip(
                label: Text(isA ? widget.teamA : widget.teamB),
                selected: _isA == isA,
                onSelected: _players.isNotEmpty
                    ? null
                    : (_) => setState(() {
                        _isA = isA;
                        _out =
                            (isA
                                    ? widget.rotation.view.a
                                    : widget.rotation.view.b)
                                .first;
                        _error = null;
                      }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_players.isNotEmpty) ...[
          for (final p in _players)
            Row(
              children: [
                Expanded(child: Text('#${p.$1} out · #${p.$2} in')),
                IconButton(
                  tooltip: 'Remove pending change',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _players.remove(p)),
                ),
              ],
            ),
          const SizedBox(height: 8),
        ],
        Text(widget.correction ? 'Current number' : 'Player out'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final n
                in (_isA ? widget.rotation.view.a : widget.rotation.view.b)
                    .where((n) => !_players.any((p) => p.$1 == n)))
              ChoiceChip(
                label: Text('#$n'),
                selected: n == _out,
                onSelected: (_) => setState(() {
                  _out = n;
                  _error = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _number,
          keyboardType: TextInputType.number,
          scrollPadding: KeyboardSupport.scrollPadding,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          decoration: InputDecoration(
            labelText: widget.correction ? 'Correct number' : 'Player in',
            errorText: _error,
            errorMaxLines: 5,
          ),
        ),
        if (!widget.correction && _players.length < 5)
          TextButton.icon(
            onPressed: _addPlayer,
            icon: const Icon(Icons.add),
            label: const Text('Add player to this request'),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          try {
            final result = _result(
              includeInput: _number.text.isNotEmpty || _players.isEmpty,
            );
            FocusManager.instance.primaryFocus?.unfocus();
            Navigator.pop(context, result);
          } catch (error) {
            setState(
              () => _error = error is StateError
                  ? error.message
                  : 'Check the player numbers.',
            );
          }
        },
        child: Text(
          widget.correction ? 'Save correction' : 'Confirm substitution',
        ),
      ),
    ],
  );
}
