import 'package:flutter/material.dart';
import '../widgets/keyboard_support.dart';
import '../app/app_shell.dart';

import '../data/match_repository.dart';
import '../data/match_draft_repository.dart';
import '../models/set_score.dart';
import '../models/volleyball_match.dart';
import '../models/toss_details.dart';
import '../logic/volleyball_rules.dart';
import '../logic/live_match_session.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/gradient_background.dart';
import '../widgets/liquid_glass_panel.dart';
import '../widgets/glass_match_dialog.dart';
import '../widgets/match_summary_widgets.dart';
import '../widgets/undo_point_button.dart';
import '../widgets/leave_match_button.dart';
import '../models/set_rotation.dart';
import '../widgets/rotation_dialogs.dart';
import '../widgets/movable_rotation_overlay.dart';
import 'final_scorecard_screen.dart';
import 'toss_setup_screen.dart';

class _LeaveOption extends StatelessWidget {
  final IconData icon;
  final String title, description;
  final Color color;
  final VoidCallback onTap;
  const _LeaveOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.color = AppTheme.primary,
  });
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withValues(alpha: 0.24)),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 23),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right, size: 18, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LiveMatchScreen extends StatefulWidget {
  final String teamA, teamB, firstServer;
  final String? tossWinner;
  final String tossChoice;
  final int bestOf, pointsPerSet;
  final bool teamAStartsLeft;
  final MatchRepository? repository;
  final Map<String, dynamic>? draft;
  final SetRotation? rotation;
  final bool askRotation;

  const LiveMatchScreen({
    super.key,
    required this.teamA,
    required this.teamB,
    required this.bestOf,
    required this.pointsPerSet,
    required this.firstServer,
    required this.teamAStartsLeft,
    this.tossWinner,
    this.tossChoice = 'Serve',
    this.repository,
    this.draft,
    this.rotation,
    this.askRotation = false,
  });

  factory LiveMatchScreen.fromDraft(Map<String, dynamic> draft) =>
      LiveMatchScreen(
        teamA: draft['teamA'] as String,
        teamB: draft['teamB'] as String,
        firstServer: draft['initialServer'] as String,
        teamAStartsLeft: draft['initialLeft'] as bool,
        bestOf: draft['bestOf'] as int,
        pointsPerSet: draft['pointsPerSet'] as int,
        tossWinner: draft['tossWinner'] as String?,
        tossChoice: draft['tossChoice'] as String,
        draft: draft,
      );

  @override
  State<LiveMatchScreen> createState() => _LiveMatchScreenState();
}

class _LiveMatchScreenState extends State<LiveMatchScreen> {
  late final MatchRepository _repository;
  final List<SetScore> _sets = [];
  final List<String> _events = [];
  final List<String> _aTimeouts = [], _bTimeouts = [];
  bool _timeoutOpen = false;
  int _a = 0, _b = 0, _set = 1, _aSets = 0, _bSets = 0;
  bool _busy = false;
  late String _server, _firstServer;
  late bool _aStartsLeft;
  VolleyballMatch? _pendingMatch;
  String? _saveError;
  int? _decidingTarget;
  bool _needsDecidingSetup = false;
  TossResult? _decidingToss;
  late TossResult _openingToss;
  bool _editingToss = false;
  bool _skippedToss = false;
  Route<dynamic>? _sessionRoute;
  bool _allowExit = false;
  late String _matchId;
  SetRotation? _rotation;
  bool _rotationEnabled = false,
      _rotationNeedsSetup = false,
      _rotationOpen = false;
  bool _rotationChoicePending = false;
  Map<String, dynamic> _snapshot() => {
    'version': 1,
    'id': _matchId,
    'savedAt': DateTime.now().toIso8601String(),
    'teamA': widget.teamA,
    'teamB': widget.teamB,
    'initialServer': _openingToss.firstServer,
    'initialLeft': _openingToss.teamAStartsLeft,
    'bestOf': widget.bestOf,
    'pointsPerSet': widget.pointsPerSet,
    'tossWinner': _openingToss.winner,
    'tossChoice': _openingToss.choice,
    'a': _a,
    'b': _b,
    'set': _set,
    'aSets': _aSets,
    'bSets': _bSets,
    'server': _server,
    'firstServer': _firstServer,
    'aStartsLeft': _aStartsLeft,
    'events': List.of(_events),
    'aTimeouts': List.of(_aTimeouts),
    'bTimeouts': List.of(_bTimeouts),
    'sets': _sets.map((s) => s.toJson()).toList(),
    'rotationEnabled': _rotationEnabled,
    'rotationChoicePending': _rotationChoicePending,
    'rotationNeedsSetup': _rotationNeedsSetup,
    'rotation': _rotation?.toJson(),
    'decidingTarget': _decidingTarget,
    'needsDecidingSetup': _needsDecidingSetup,
    'decidingToss': _decidingToss == null
        ? null
        : {
            'winner': _decidingToss!.winner,
            'choice': _decidingToss!.choice,
            'server': _decidingToss!.firstServer,
            'left': _decidingToss!.teamAStartsLeft,
          },
  };

  void _publishScore() {
    if (!mounted ||
        _pendingMatch != null ||
        _sessionRoute == null ||
        LiveMatchSession.liveRoute != _sessionRoute) {
      return;
    }
    LiveMatchSession.score.value = LiveScore(
      widget.teamA,
      widget.teamB,
      _a,
      _b,
      _aSets,
      _bSets,
      _set,
    );
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    WidgetsBinding.instance.addPostFrameCallback((_) => _publishScore());
  }

  int get _needed => widget.bestOf ~/ 2 + 1;
  int get _target => _set == widget.bestOf
      ? VolleyballRules.finalSetTarget(
          widget.bestOf,
          widget.pointsPerSet,
          selectedTarget: _decidingTarget,
        )
      : widget.pointsPerSet;
  int get _switchPoint => VolleyballRules.finalCourtSwitchPoint(_target);
  bool get _courtsSwapped =>
      _set == widget.bestOf && (_a > _b ? _a : _b) >= _switchPoint;
  bool get _aOnLeft => _courtsSwapped ? !_aStartsLeft : _aStartsLeft;
  bool get _complete => (_a > _b ? _a : _b) >= _target && (_a - _b).abs() >= 2;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MatchRepository();
    _openingToss = TossResult(
      winner: widget.tossWinner ?? widget.teamA,
      choice: widget.tossChoice,
      firstServer: widget.firstServer,
      teamAStartsLeft: widget.teamAStartsLeft,
    );
    _server = _firstServer = widget.firstServer;
    _aStartsLeft = widget.teamAStartsLeft;
    _rotation = widget.rotation;
    _rotationEnabled = _rotation != null;
    _rotationChoicePending = widget.askRotation && !_rotationEnabled;
    final draft = widget.draft;
    _matchId =
        draft?['id'] as String? ??
        DateTime.now().microsecondsSinceEpoch.toString();
    if (draft != null) {
      _a = draft['a'] as int;
      _b = draft['b'] as int;
      _set = draft['set'] as int;
      _aSets = draft['aSets'] as int;
      _bSets = draft['bSets'] as int;
      _server = draft['server'] as String;
      _firstServer = draft['firstServer'] as String;
      _aStartsLeft = draft['aStartsLeft'] as bool;
      _events.addAll(List<String>.from(draft['events'] as List));
      _aTimeouts.addAll(List<String>.from(draft['aTimeouts'] as List));
      _bTimeouts.addAll(List<String>.from(draft['bTimeouts'] as List));
      _sets.addAll(
        (draft['sets'] as List).map(
          (s) => SetScore.fromJson(s as Map<String, dynamic>),
        ),
      );
      _decidingTarget = draft['decidingTarget'] as int?;
      _needsDecidingSetup = draft['needsDecidingSetup'] as bool;
      _rotationEnabled = draft['rotationEnabled'] as bool? ?? _rotationEnabled;
      _rotationChoicePending =
          draft['rotationChoicePending'] as bool? ?? _rotationChoicePending;
      _rotationNeedsSetup = draft['rotationNeedsSetup'] as bool? ?? false;
      if (draft['rotation'] != null) {
        _rotation = SetRotation.fromJson(
          Map<String, dynamic>.from(draft['rotation'] as Map),
        );
      }
      final toss = draft['decidingToss'] as Map<String, dynamic>?;
      if (toss != null) {
        _decidingToss = TossResult(
          winner: toss['winner'] as String,
          choice: toss['choice'] as String,
          firstServer: toss['server'] as String,
          teamAStartsLeft: toss['left'] as bool,
        );
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sessionRoute = ModalRoute.of(context);
      LiveMatchSession.liveRoute = _sessionRoute;
      LiveMatchSession.discardAndStartNew = _discardAndStartNew;
      LiveMatchSession.resume = () {
        if (mounted) {
          Navigator.of(context).popUntil((route) => route == _sessionRoute);
        }
      };
      _publishScore();
      if (_rotationChoicePending) _chooseInitialRotation();
    });
  }

  Future<void> _chooseInitialRotation() async {
    if (!_rotationChoicePending || _rotationOpen || _busy) return;
    _rotationOpen = true;
    bool? enabled;
    try {
      enabled = await chooseRotation(
        context,
        teamA: widget.teamA,
        teamB: widget.teamB,
        aOnLeft: _aOnLeft,
      );
    } finally {
      _rotationOpen = false;
    }
    if (!mounted || enabled == null) return;
    setState(() {
      _rotationChoicePending = false;
      _rotationEnabled = enabled!;
      _rotationNeedsSetup = enabled;
    });
    if (enabled) await _setupSetRotation();
  }

  Future<void> _setupSetRotation() async {
    if (!_rotationEnabled ||
        _rotationOpen ||
        _needsDecidingSetup ||
        !_rotationNeedsSetup) {
      return;
    }
    _rotationOpen = true;
    try {
      final previous = _sets.isEmpty ? null : _sets.last.rotation;
      final result = await setupRotation(
        context,
        teamA: widget.teamA,
        teamB: widget.teamB,
        set: _set,
        aOnLeft: _aOnLeft,
        firstServingA: _firstServer == widget.teamA,
        initialA: previous?.view.a,
        initialB: previous?.view.b,
      );
      if (!mounted || result == null) return;
      setState(() {
        _rotation = result;
        _rotationNeedsSetup = false;
      });
    } finally {
      _rotationOpen = false;
    }
  }

  Future<void> _showRotation() async {
    if (!_rotationEnabled ||
        _busy ||
        _timeoutOpen ||
        _pendingMatch != null ||
        _rotationOpen) {
      return;
    }
    if (_needsDecidingSetup) {
      await _configureDecidingSet();
      return;
    }
    if (_rotationNeedsSetup) {
      await _setupSetRotation();
      return;
    }
    if (_rotation == null) return;
    _rotationOpen = true;
    try {
      final command = await viewRotation(
        context,
        teamA: widget.teamA,
        teamB: widget.teamB,
        set: _set,
        aOnLeft: _aOnLeft,
        rotation: _rotation!,
      );
      if (!mounted || command == null) return;
      SetRotation? updated;
      if (command == RotationCommand.undo) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => GlassMatchDialog(
            title: const Text('Undo last lineup change?'),
            content: const Text(
              'Revert the latest substitution or number correction. Scores stay unchanged.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Undo change'),
              ),
            ],
          ),
        );
        if (confirmed == true) updated = _rotation!.undoChange();
      } else {
        updated = await changeRotation(
          context,
          rotation: _rotation!,
          teamA: widget.teamA,
          teamB: widget.teamB,
          correction: command == RotationCommand.correct,
        );
      }
      if (!mounted || updated == null) return;
      setState(() => _rotation = updated);
    } finally {
      _rotationOpen = false;
    }
    if (mounted) await _showRotation();
  }

  void _clearSession() {
    if (LiveMatchSession.liveRoute == _sessionRoute) {
      LiveMatchSession.liveRoute = null;
      LiveMatchSession.discardAndStartNew = null;
      LiveMatchSession.resume = null;
      // Schedule notifications outside the route's disposal/build phase.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (LiveMatchSession.liveRoute == null) {
          LiveMatchSession.score.value = null;
        }
      });
    }
  }

  @override
  void dispose() {
    _clearSession();
    super.dispose();
  }

  Future<void> _discardAndStartNew() async {
    if (_busy || _pendingMatch != null) return;
    await MatchDraftRepository().clear();
    if (!mounted) return;
    setState(() => _allowExit = true);
    _clearSession();
    LiveMatchSession.score.value = null;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) AppShell.startNewMatch(context);
  }

  Future<void> _editToss() async {
    if (_busy || _timeoutOpen || _pendingMatch != null || _editingToss) return;
    _editingToss = true;
    var deciding = false;
    if (_decidingToss != null) {
      final selection = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: const Text('Which toss do you want to edit?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Opening toss'),
                onTap: () => Navigator.pop(dialogContext, false),
              ),
              ListTile(
                title: Text('Set ${widget.bestOf} deciding toss'),
                onTap: () => Navigator.pop(dialogContext, true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted || selection == null) {
        _editingToss = false;
        return;
      }
      deciding = selection;
    }
    if (!mounted) return;
    final result = await Navigator.of(context).push<TossResult>(
      MaterialPageRoute(
        builder: (routeContext) => TossSetupScreen(
          teamA: widget.teamA,
          teamB: widget.teamB,
          bestOf: widget.bestOf,
          pointsPerSet: _target,
          decidingSet: deciding,
          editing: true,
          initialResult: deciding ? _decidingToss : _openingToss,
          onComplete: (toss) => Navigator.of(routeContext).pop(toss),
        ),
      ),
    );
    if (!mounted) return;
    _editingToss = false;
    if (result == null) return;
    setState(() {
      if (deciding) {
        _decidingToss = result;
        _aStartsLeft = result.teamAStartsLeft;
        _firstServer = result.firstServer;
      } else {
        _openingToss = result;
        if (_decidingToss == null) {
          _aStartsLeft = _set.isOdd
              ? result.teamAStartsLeft
              : !result.teamAStartsLeft;
          _firstServer = _set.isOdd
              ? result.firstServer
              : result.firstServer == widget.teamA
              ? widget.teamB
              : widget.teamA;
        }
        for (var i = 0; i < _sets.length; i++) {
          final old = _sets[i];
          if (old.setNumber == widget.bestOf && _decidingToss != null) continue;
          _sets[i] = SetScore(
            setNumber: old.setNumber,
            teamAScore: old.teamAScore,
            teamBScore: old.teamBScore,
            targetPoints: old.targetPoints,
            firstServer: old.setNumber.isOdd
                ? result.firstServer
                : result.firstServer == widget.teamA
                ? widget.teamB
                : widget.teamA,
            teamAStartsLeft: old.setNumber.isOdd
                ? result.teamAStartsLeft
                : !result.teamAStartsLeft,
            teamATimeouts: old.teamATimeouts,
            teamBTimeouts: old.teamBTimeouts,
            courtSwitchPoint: old.courtSwitchPoint,
            rotation: old.rotation?.withFirstServer(
              (old.setNumber.isOdd
                      ? result.firstServer
                      : result.firstServer == widget.teamA
                      ? widget.teamB
                      : widget.teamA) ==
                  widget.teamA,
            ),
          );
        }
      }
      _server = _events.isEmpty ? _firstServer : _events.last;
      _rotation = _rotation?.withFirstServer(_firstServer == widget.teamA);
    });
    if (widget.draft != null) {
      try {
        await MatchDraftRepository().save(_snapshot());
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Toss corrected in this match. Save your draft again to keep the correction.',
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _navigateAway(int index, {bool fromBack = false}) async {
    if ((index == 2 && !fromBack) ||
        _busy ||
        _timeoutOpen ||
        _pendingMatch != null) {
      return;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: const Text('Leave live match?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LeaveOption(
              icon: Icons.sports_volleyball,
              title: 'Keep scoring',
              description: 'Stay here and continue the match.',
              onTap: () => Navigator.pop(dialogContext),
            ),
            const SizedBox(height: 10),
            _LeaveOption(
              icon: Icons.save_outlined,
              title: 'Save draft & leave',
              description:
                  'Save on this device and resume later, even after reopening.',
              color: const Color(0xFFFFDB9B),
              onTap: () => Navigator.pop(dialogContext, 'draft'),
            ),
            const SizedBox(height: 10),
            _LeaveOption(
              icon: Icons.open_in_new,
              title: 'Keep match live',
              description: 'Browse other tabs with the live score bar visible.',
              onTap: () => Navigator.pop(dialogContext, 'keep'),
            ),
            const SizedBox(height: 10),
            _LeaveOption(
              icon: Icons.stop_circle_outlined,
              title: 'Stop match',
              description:
                  'Enter a reason and save as stopped in Past Matches. Excluded from rankings.',
              color: const Color(0xFFFFA8AC),
              onTap: () => Navigator.pop(dialogContext, 'stop'),
            ),
          ],
        ),
        actions: const [],
      ),
    );
    if (!mounted) return;
    if (action == 'keep') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AppShell(
            key: AppShell.browserKey,
            initialIndex: index,
            liveBrowser: true,
          ),
        ),
      );
    } else if (action == 'stop') {
      await _stopMatch();
    } else if (action == 'draft') {
      setState(() => _busy = true);
      try {
        await MatchDraftRepository().save(_snapshot());
      } catch (_) {
        if (!mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update the draft. Your live match is still open.',
            ),
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _allowExit = true);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _clearSession();
      AppShell.openTab(context, index);
    }
  }

  void _point(String team) {
    if (_busy ||
        _rotationOpen ||
        _rotationChoicePending ||
        _rotationNeedsSetup ||
        _needsDecidingSetup ||
        _pendingMatch != null) {
      return;
    }
    setState(() {
      _rotation = _rotation?.point(team == widget.teamA);
      if (team == widget.teamA) {
        _a++;
      } else {
        _b++;
      }
      _server = team;
      _events.add(team);
    });
    if (_complete) _confirmSet();
  }

  void _undo() {
    if (_events.isEmpty || _busy || _rotationOpen || _pendingMatch != null) {
      return;
    }
    if (_rotation != null && !_rotation!.canUndoPoint) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: const Text('Lineup changed after this point'),
          content: const Text(
            'Open Rotation and undo the later lineup change first. Then undo this point so the player positions stay correct.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Keep scoring'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showRotation();
              },
              child: const Text('Open rotation'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() {
      _rotation = _rotation?.undoPoint();
      final team = _events.removeLast();
      if (team == widget.teamA) {
        _a--;
      } else {
        _b--;
      }
      _server = _events.isEmpty ? _firstServer : _events.last;
    });
  }

  Future<void> _confirmSet() async {
    setState(() => _busy = true);
    final aWon = _a > _b;
    final winner = aWon ? widget.teamA : widget.teamB;
    final isFinal = (aWon ? _aSets : _bSets) + 1 == _needed;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => GlassMatchDialog(
        title: Row(
          children: [
            Expanded(
              child: Text(isFinal ? 'Confirm match result' : 'Set complete'),
            ),
            UndoPointButton(
              compact: true,
              tooltip: 'Close and undo last point',
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
          ],
        ),
        content: Text(
          '$winner wins Set $_set, $_a–$_b.\n\n'
          'Was the last point accidental? Close to undo it and continue scoring.',
        ),
        actions: [
          UndoPointButton(onPressed: () => Navigator.pop(dialogContext, false)),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isFinal ? 'Finish match' : 'Start Set ${_set + 1}'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      _undo();
      return;
    }
    _sets.add(
      SetScore(
        setNumber: _set,
        teamAScore: _a,
        teamBScore: _b,
        targetPoints: _target,
        firstServer: _firstServer,
        teamAStartsLeft: _aStartsLeft,
        teamATimeouts: List.of(_aTimeouts),
        teamBTimeouts: List.of(_bTimeouts),
        courtSwitchPoint: _courtsSwapped ? _switchPoint : null,
        rotation: _rotation,
      ),
    );
    if (aWon) {
      _aSets++;
    } else {
      _bSets++;
    }
    if (isFinal) {
      _pendingMatch = VolleyballMatch(
        id: _matchId,
        teamA: widget.teamA,
        teamB: widget.teamB,
        bestOf: widget.bestOf,
        pointsPerSet: widget.pointsPerSet,
        completedAt: DateTime.now(),
        sets: List.of(_sets),
        winner: winner,
        tosses: [
          if (_openingToss.winner.isNotEmpty)
            TossDetails(
              setNumber: 1,
              winner: _openingToss.winner,
              choice: _openingToss.choice,
              firstServer: _openingToss.firstServer,
              teamAStartsLeft: _openingToss.teamAStartsLeft,
            ),
          if (_decidingToss != null)
            TossDetails(
              setNumber: widget.bestOf,
              winner: _decidingToss!.winner,
              choice: _decidingToss!.choice,
              firstServer: _decidingToss!.firstServer,
              teamAStartsLeft: _decidingToss!.teamAStartsLeft,
            ),
        ],
        decidingTossSkipped: _set == widget.bestOf ? _skippedToss : null,
      );
      await _saveMatch();
      return;
    }
    setState(() {
      _set++;
      _a = _b = 0;
      _events.clear();
      _aTimeouts.clear();
      _bTimeouts.clear();
      _firstServer = _firstServer == widget.teamA ? widget.teamB : widget.teamA;
      _server = _firstServer;
      _aStartsLeft = !_aStartsLeft;
      _busy = false;
      _needsDecidingSetup = _set == widget.bestOf;
      _rotation = null;
      _rotationNeedsSetup = _rotationEnabled;
    });
    if (_needsDecidingSetup) {
      await _configureDecidingSet();
    } else {
      await _setupSetRotation();
    }
  }

  Future<void> _configureDecidingSet() async {
    const useToss = true;
    var target = _decidingTarget ?? widget.pointsPerSet;
    if (widget.bestOf == 3) {
      final accepted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) => GlassMatchDialog(
            title: const Text('Set 3 setup'),
            subtitle: 'One set to decide the match. Choose how to play.',
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('A new toss is required before the deciding set.'),
                  const SizedBox(height: 12),
                  const Text('Points for Set 3'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        {
                              widget.pointsPerSet,
                              ...[
                                20,
                                15,
                                10,
                              ].where((p) => p < widget.pointsPerSet),
                            }
                            .map(
                              (p) => ChoiceChip(
                                label: Text('$p points'),
                                selected: target == p,
                                showCheckmark: false,
                                selectedColor: AppTheme.primary,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.06,
                                ),
                                labelStyle: TextStyle(
                                  color: target == p
                                      ? const Color(0xFF041529)
                                      : AppTheme.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                                side: BorderSide(
                                  color: target == p
                                      ? AppTheme.primary
                                      : Colors.white.withValues(alpha: 0.18),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                onSelected: (_) => update(() => target = p),
                              ),
                            )
                            .toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Back'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: const Color(0xFF041529),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: const Text('Continue to toss'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || accepted != true) return;
    }
    TossResult? toss;
    if (useToss) {
      toss = await Navigator.of(context).push<TossResult>(
        MaterialPageRoute(
          builder: (routeContext) => TossSetupScreen(
            teamA: widget.teamA,
            teamB: widget.teamB,
            bestOf: widget.bestOf,
            pointsPerSet: widget.bestOf == 5 ? _target : target,
            decidingSet: true,
            onComplete: (result) => Navigator.of(routeContext).pop(result),
          ),
        ),
      );
      if (!mounted || toss == null) return;
    }
    setState(() {
      _decidingTarget = target;
      _decidingToss = toss;
      _skippedToss = !useToss;
      if (toss != null) {
        _firstServer = _server = toss.firstServer;
        _aStartsLeft = toss.teamAStartsLeft;
      }
      _needsDecidingSetup = false;
    });
    await _setupSetRotation();
  }

  Future<void> _saveMatch() async {
    setState(() {
      _busy = true;
      _saveError = null;
    });
    try {
      await _repository.save(_pendingMatch!);
      if (widget.draft != null) {
        try {
          await MatchDraftRepository().clear();
        } catch (_) {
          // Loading a draft also checks completed match IDs, so a leftover
          // snapshot cannot resume an already-completed match.
          MatchDraftRepository.available.value = false;
        }
      }
      if (!mounted) return;
      AppShell.resetNewMatchSetup();
      LiveMatchSession.score.value = null;
      _clearSession();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              FinalScorecardScreen(match: _pendingMatch!, justCompleted: true),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _saveError =
            'The result could not be saved on this device. Your scorecard is still here. Retry saving.';
      });
    }
  }

  Future<void> _stopMatch() async {
    if (_busy || _timeoutOpen || _pendingMatch != null) return;
    var reason = '';
    String? error;
    final confirmedReason = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => GlassMatchDialog(
          title: const Text('Stop this match?'),
          subtitle: 'The current score will be saved without a winner.',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Tell us why play cannot continue, for example rain, injury, or a venue issue. '
                'Stopped matches do not count toward rankings.',
              ),
              const SizedBox(height: 16),
              TextField(
                scrollPadding: KeyboardSupport.scrollPadding,
                autofocus: true,
                maxLength: 300,
                minLines: 2,
                maxLines: 4,
                onChanged: (value) => reason = value,
                decoration: InputDecoration(
                  labelText: 'Reason for stopping',
                  hintText: 'e.g. Heavy rain',
                  errorText: error,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Keep playing'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB62C49),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (reason.trim().isEmpty) {
                  update(() => error = 'Please enter a reason.');
                  return;
                }
                Navigator.pop(dialogContext, reason.trim());
              },
              child: const Text('Stop & save match'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmedReason == null) return;
    _pendingMatch = VolleyballMatch(
      id: _matchId,
      teamA: widget.teamA,
      teamB: widget.teamB,
      bestOf: widget.bestOf,
      pointsPerSet: widget.pointsPerSet,
      completedAt: DateTime.now(),
      sets: List.of(_sets),
      winner: '',
      status: 'stopped',
      stopReason: confirmedReason,
      unfinishedSet: SetScore(
        setNumber: _set,
        teamAScore: _a,
        teamBScore: _b,
        targetPoints: _target,
        firstServer: _firstServer,
        teamAStartsLeft: _aStartsLeft,
        teamATimeouts: List.of(_aTimeouts),
        teamBTimeouts: List.of(_bTimeouts),
        courtSwitchPoint: _courtsSwapped ? _switchPoint : null,
        rotation: _rotation,
      ),
      tosses: [
        if (_openingToss.winner.isNotEmpty)
          TossDetails(
            setNumber: 1,
            winner: _openingToss.winner,
            choice: _openingToss.choice,
            firstServer: _openingToss.firstServer,
            teamAStartsLeft: _openingToss.teamAStartsLeft,
          ),
        if (_decidingToss != null)
          TossDetails(
            setNumber: widget.bestOf,
            winner: _decidingToss!.winner,
            choice: _decidingToss!.choice,
            firstServer: _decidingToss!.firstServer,
            teamAStartsLeft: _decidingToss!.teamAStartsLeft,
          ),
      ],
    );
    await _saveMatch();
  }

  Future<void> _requestTimeout(bool isA) async {
    // FIVB 15.2.1: consecutive time-outs are allowed at the same score.
    // Enforce the two-per-team limit, without requiring an intervening rally.
    final timeouts = isA ? _aTimeouts : _bTimeouts;
    if (timeouts.length >= 2 ||
        _timeoutOpen ||
        _busy ||
        _pendingMatch != null ||
        _rotationNeedsSetup ||
        _rotationChoicePending ||
        _needsDecidingSetup) {
      return;
    }
    final team = isA ? widget.teamA : widget.teamB;
    setState(() => _timeoutOpen = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: Text('$team time-out'),
        content: Text(
          'Set $_set · ${widget.teamA} $_a — $_b ${widget.teamB}\n'
          'Use time-out ${timeouts.length + 1} of 2? Duration: 30 seconds.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Record time-out'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() {
      if (confirmed == true) timeouts.add('$_a–$_b');
      _timeoutOpen = false;
    });
  }

  Widget _teamPanel(bool isA) {
    final team = isA ? widget.teamA : widget.teamB;
    final points = isA ? _a : _b;
    final sets = isA ? _aSets : _bSets;
    final left = isA == _aOnLeft;
    final usedTimeouts = isA ? _aTimeouts.length : _bTimeouts.length;
    return LiquidGlassPanel(
      key: ValueKey('court-panel-$team'),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(
            left ? 'LEFT COURT' : 'RIGHT COURT',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Text(
            team,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(
            '$points',
            style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold),
          ),
          Text(
            '$sets sets won',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            _server == team ? '• SERVING' : 'RECEIVING',
            style: TextStyle(
              color: _server == team
                  ? AppTheme.primary
                  : AppTheme.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: ValueKey('point-$team'),
              onPressed:
                  _busy ||
                      _rotationChoicePending ||
                      _rotationNeedsSetup ||
                      _needsDecidingSetup ||
                      _pendingMatch != null
                  ? null
                  : () => _point(team),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                backgroundColor: AppTheme.primary,
                foregroundColor: const Color(0xFF041529),
              ),
              child: const Text('+1 Point'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: ValueKey('timeout-$team'),
              onPressed:
                  _busy ||
                      _timeoutOpen ||
                      _rotationChoicePending ||
                      _needsDecidingSetup ||
                      _rotationNeedsSetup ||
                      _pendingMatch != null ||
                      usedTimeouts >= 2
                  ? null
                  : () => _requestTimeout(isA),
              child: Text('Time-out $usedTimeouts/2'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowExit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _editToss();
      },
      child: GradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBrandHeader(showLiveBanner: false, onBack: _editToss),
          bottomNavigationBar: RouteGlassFooter(
            selectedIndex: 2,
            onSelected: _navigateAway,
          ),
          body: MovableRotationOverlay(
            visible: _rotationEnabled && _pendingMatch == null,
            onPressed: _busy || _timeoutOpen ? null : _showRotation,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      18,
                      16,
                      _rotationEnabled ? 100 : 28,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _pendingMatch?.isStopped == true
                                    ? 'Match stopped'
                                    : _pendingMatch != null
                                    ? 'Match complete'
                                    : 'Live match',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            LeaveMatchButton(
                              onDiscard:
                                  _busy || _timeoutOpen || _pendingMatch != null
                                  ? null
                                  : _discardAndStartNew,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _pendingMatch != null
                              ? matchResultLabel(_pendingMatch!)
                              : 'SET $_set OF ${widget.bestOf} · TARGET $_target · WIN BY 2',
                          style: TextStyle(
                            color: _pendingMatch != null
                                ? AppTheme.secondary
                                : AppTheme.primary,
                            fontSize: _pendingMatch != null ? 22 : 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (_set == widget.bestOf && !_needsDecidingSetup)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _courtsSwapped
                                  ? 'Sides changed at $_switchPoint points · Score buttons now match the new court sides.'
                                  : 'Final-set court change when either team reaches $_switchPoint points.',
                              style: const TextStyle(color: AppTheme.secondary),
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: LiquidGlassPanel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Toss winner: ${_openingToss.winner}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Choice: ${_openingToss.choice} · First serve: ${_openingToss.firstServer}',
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_decidingToss != null || _skippedToss) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: LiquidGlassPanel(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Set ${widget.bestOf} toss',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _skippedToss
                                            ? 'No new toss'
                                            : 'Winner: ${_decidingToss!.winner}',
                                      ),
                                      if (_decidingToss != null)
                                        Text(
                                          'Choice: ${_decidingToss!.choice} · First serve: ${_decidingToss!.firstServer}',
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (_needsDecidingSetup)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: FilledButton(
                              onPressed: _configureDecidingSet,
                              child: const Text('Set up deciding set'),
                            ),
                          ),
                        if (_rotationNeedsSetup && !_needsDecidingSetup)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: FilledButton.icon(
                              onPressed: _setupSetRotation,
                              icon: const Icon(Icons.grid_on_outlined),
                              label: Text('Set $_set starting lineup required'),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _teamPanel(_aOnLeft)),
                            const SizedBox(width: 12),
                            Expanded(child: _teamPanel(!_aOnLeft)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: UndoPointButton(
                            onPressed:
                                _events.isEmpty ||
                                    _busy ||
                                    _pendingMatch != null
                                ? null
                                : _undo,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: OutlinedButton.icon(
                            onPressed:
                                _busy || _timeoutOpen || _pendingMatch != null
                                ? null
                                : _stopMatch,
                            icon: const Icon(Icons.stop_circle_outlined),
                            label: const Text('Stop match'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFFFA8AC),
                            ),
                          ),
                        ),
                        if (_busy && _pendingMatch != null)
                          const Center(
                            child: Column(
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 8),
                                Text('Saving scorecard…'),
                              ],
                            ),
                          ),
                        if (_saveError != null) ...[
                          Text(_saveError!),
                          FilledButton(
                            onPressed: _saveMatch,
                            child: const Text('Retry save'),
                          ),
                        ],
                        if (_sets.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Completed sets',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          ..._sets.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: SetScoreCard(
                                score: s,
                                teamA: widget.teamA,
                                teamB: widget.teamB,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
