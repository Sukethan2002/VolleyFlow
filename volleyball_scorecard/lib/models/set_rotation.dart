/// Set-local rotational slots. Court sides are deliberately kept outside this
/// model: changing ends must never rotate players or change the server.
class SetRotation {
  final List<int> initialA, initialB;
  final bool firstServingA;
  final List<Map<String, dynamic>> actions;

  SetRotation({
    required List<int> initialA,
    required List<int> initialB,
    required this.firstServingA,
    List<Map<String, dynamic>> actions = const [],
  }) : initialA = List.unmodifiable(initialA),
       initialB = List.unmodifiable(initialB),
       actions = List.unmodifiable(
         actions.map(
           (e) => Map<String, dynamic>.unmodifiable({
             ...e,
             if (e['players'] is List)
               'players': List.unmodifiable(
                 (e['players'] as List).map(
                   (p) => Map<String, dynamic>.unmodifiable(
                     Map<String, dynamic>.from(p as Map),
                   ),
                 ),
               ),
           }),
         ),
       ) {
    _lineup(this.initialA);
    _lineup(this.initialB);
    if (actions.length > 10000) {
      throw const FormatException('Rotation history is too large.');
    }
  }

  static bool validNumber(int n) => n >= 1 && n <= 99;
  static void _lineup(List<int> values) {
    if (values.length != 6 ||
        values.toSet().length != 6 ||
        values.any((n) => !validNumber(n))) {
      throw const FormatException(
        'Enter six different jersey numbers (1–99) for each team.',
      );
    }
  }

  late final RotationView view = _replay();
  bool get canUndoPoint =>
      actions.isNotEmpty && actions.last['type'] == 'point';
  bool get canUndoChange =>
      actions.isNotEmpty && actions.last['type'] != 'point';
  List<Map<String, dynamic>> get changes =>
      actions.where((e) => e['type'] != 'point').toList();

  SetRotation point(bool teamA) =>
      _append({'type': 'point', 'team': teamA ? 'A' : 'B'});
  SetRotation substitute(bool teamA, int outgoing, int incoming) =>
      substituteMany(teamA, [(outgoing, incoming)]);
  SetRotation substituteMany(bool teamA, List<(int, int)> players) => _append({
    'type': 'substitution',
    'team': teamA ? 'A' : 'B',
    'players': players.map((p) => {'from': p.$1, 'to': p.$2}).toList(),
    'a': view.scoreA,
    'b': view.scoreB,
  });
  SetRotation correctNumber(bool teamA, int outgoing, int incoming) => _append({
    'type': 'correction',
    'team': teamA ? 'A' : 'B',
    'from': outgoing,
    'to': incoming,
    'a': view.scoreA,
    'b': view.scoreB,
  });
  SetRotation _append(Map<String, dynamic> action) {
    final result = SetRotation(
      initialA: initialA,
      initialB: initialB,
      firstServingA: firstServingA,
      actions: [...actions, action],
    );
    result.view; // Validate the complete transition before exposing new state.
    return result;
  }

  SetRotation undoPoint() {
    if (!canUndoPoint) {
      throw StateError('Undo later lineup changes before this point.');
    }
    return _withoutLast();
  }

  SetRotation undoChange() {
    if (!canUndoChange) {
      throw StateError('There is no latest lineup change to undo.');
    }
    return _withoutLast();
  }

  SetRotation _withoutLast() => SetRotation(
    initialA: initialA,
    initialB: initialB,
    firstServingA: firstServingA,
    actions: actions.sublist(0, actions.length - 1),
  );
  SetRotation withFirstServer(bool teamA) => SetRotation(
    initialA: initialA,
    initialB: initialB,
    firstServingA: teamA,
    actions: actions,
  );

  RotationView _replay() {
    final a = _TeamRotation(initialA), b = _TeamRotation(initialB);
    var servingA = firstServingA, scoreA = 0, scoreB = 0;
    final requested = <bool>{};
    for (final action in actions) {
      if (!['A', 'B'].contains(action['team'])) {
        throw const FormatException('Invalid rotation team.');
      }
      final isA = action['team'] == 'A';
      final team = isA ? a : b;
      if (action['type'] == 'point') {
        requested.clear();
        if (isA != servingA) team.offset = (team.offset + 1) % 6;
        servingA = isA;
        if (isA) {
          scoreA++;
        } else {
          scoreB++;
        }
      } else {
        if (action['a'] != scoreA || action['b'] != scoreB) {
          throw const FormatException('Invalid lineup change or score.');
        }
        if (action['type'] == 'substitution') {
          if (!requested.add(isA)) {
            throw StateError(
              'Wait for a completed rally before another substitution request for this team. Add multiple players in one request.',
            );
          }
          final players = action['players'] as List? ?? [action];
          if (players.isEmpty || players.length > 6) {
            throw const FormatException('Choose one to six player changes.');
          }
          final changedSlots = <int>{};
          for (final player in players) {
            final change = Map<String, dynamic>.from(player as Map);
            _validateChange(change);
            final slot = team.slots.indexOf(change['from'] as int);
            if (!changedSlots.add(slot)) {
              throw StateError(
                'A rotational slot can change only once in one request.',
              );
            }
            team.substitute(change['from'] as int, change['to'] as int);
          }
        } else if (action['type'] == 'correction') {
          _validateChange(action);
          team.correct(action['from'] as int, action['to'] as int);
        } else {
          throw const FormatException('Invalid rotation action.');
        }
      }
    }
    return RotationView(
      a.positions,
      b.positions,
      servingA,
      scoreA,
      scoreB,
      a.substitutions,
      b.substitutions,
    );
  }

  static void _validateChange(Map<String, dynamic> change) {
    if (change['from'] is! int ||
        change['to'] is! int ||
        !validNumber(change['from'] as int) ||
        !validNumber(change['to'] as int)) {
      throw const FormatException('Invalid jersey number.');
    }
  }

  void validateAgainst(
    int scoreA,
    int scoreB,
    bool firstServerA, {
    List<bool>? points,
  }) {
    if (view.scoreA != scoreA ||
        view.scoreB != scoreB ||
        firstServingA != firstServerA) {
      throw const FormatException(
        'Rotation history does not match the set scores or first serve.',
      );
    }
    if (points != null) {
      final recorded = actions
          .where((e) => e['type'] == 'point')
          .map((e) => e['team'] == 'A')
          .toList();
      if (recorded.length != points.length ||
          List.generate(
            points.length,
            (i) => i,
          ).any((i) => recorded[i] != points[i])) {
        throw const FormatException(
          'Rotation point order does not match the score history.',
        );
      }
    }
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'initialA': initialA,
    'initialB': initialB,
    'firstServingA': firstServingA,
    'actions': actions,
  };
  factory SetRotation.fromJson(Map<String, dynamic> json) {
    try {
      if (json['version'] != 1) {
        throw const FormatException('Unsupported rotation version.');
      }
      final result = SetRotation(
        initialA: List<int>.from(json['initialA'] as List),
        initialB: List<int>.from(json['initialB'] as List),
        firstServingA: json['firstServingA'] as bool,
        actions: (json['actions'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );
      result.view;
      return result;
    } catch (error) {
      throw FormatException('Invalid rotation data: $error');
    }
  }
}

class RotationView {
  final List<int> a, b;
  final bool servingA;
  final int scoreA, scoreB, substitutionsA, substitutionsB;
  RotationView(
    List<int> a,
    List<int> b,
    this.servingA,
    this.scoreA,
    this.scoreB,
    this.substitutionsA,
    this.substitutionsB,
  ) : a = List.unmodifiable(a),
      b = List.unmodifiable(b);
  int get serverNumber => (servingA ? a : b).first;
}

class _TeamRotation {
  final List<int> starters, slots;
  final Map<int, int> pairs = {};
  int offset = 0, substitutions = 0;
  _TeamRotation(List<int> initial)
    : starters = List.of(initial),
      slots = List.of(initial);
  List<int> get positions => List.generate(6, (i) => slots[(i + offset) % 6]);
  void substitute(int outgoing, int incoming) {
    final slot = slots.indexOf(outgoing);
    if (slot < 0) throw StateError('Choose a player currently on court.');
    if (substitutions >= 6) {
      throw StateError(
        'This team has used its six regular substitutions for this set.',
      );
    }
    if (slots.contains(incoming)) {
      throw StateError('That number is already on court.');
    }
    if (outgoing == starters[slot]) {
      if (pairs.containsKey(slot)) {
        throw StateError(
          'This starter has already left and returned in this set.',
        );
      }
      if (starters.contains(incoming) || pairs.containsValue(incoming)) {
        throw StateError(
          'That player cannot enter a different rotational slot in this set.',
        );
      }
      pairs[slot] = incoming;
    } else if (incoming != starters[slot]) {
      throw StateError(
        'Only starter #${starters[slot]} may replace this substitute.',
      );
    }
    slots[slot] = incoming;
    substitutions++;
  }

  void correct(int outgoing, int incoming) {
    if (!slots.contains(outgoing)) {
      throw StateError('Choose a player currently on court.');
    }
    if (starters.contains(incoming) || pairs.containsValue(incoming)) {
      throw StateError('That number already belongs to a player in this set.');
    }
    for (var i = 0; i < 6; i++) {
      if (starters[i] == outgoing) starters[i] = incoming;
      if (slots[i] == outgoing) slots[i] = incoming;
    }
    for (final slot in pairs.keys.toList()) {
      if (pairs[slot] == outgoing) pairs[slot] = incoming;
    }
  }
}
