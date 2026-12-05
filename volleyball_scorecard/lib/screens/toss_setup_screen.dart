import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/gradient_background.dart';
import '../widgets/liquid_glass_panel.dart';
import 'live_match_screen.dart';
import 'new_match_screen.dart';
import '../app/app_shell.dart';
import '../logic/live_match_session.dart';
import '../data/match_draft_repository.dart';
import '../widgets/glass_match_dialog.dart';
import '../widgets/leave_match_button.dart';

class TossSetupScreen extends StatefulWidget {
  final bool decidingSet;
  final ValueChanged<TossResult>? onComplete;
  final String teamA;
  final String teamB;
  final int bestOf;
  final int pointsPerSet;
  final Map<String, dynamic>? savedDraft;
  final bool editing;
  final TossResult? initialResult;

  const TossSetupScreen({
    super.key,
    required this.teamA,
    required this.teamB,
    required this.bestOf,
    required this.pointsPerSet,
    this.decidingSet = false,
    this.onComplete,
    this.savedDraft,
    this.editing = false,
    this.initialResult,
  });

  factory TossSetupScreen.fromDraft(Map<String, dynamic> draft) =>
      TossSetupScreen(
        teamA: draft['teamA'] as String,
        teamB: draft['teamB'] as String,
        bestOf: draft['bestOf'] as int,
        pointsPerSet: draft['pointsPerSet'] as int,
        savedDraft: draft,
      );

  @override
  State<TossSetupScreen> createState() => _TossSetupScreenState();
}

class _TossSetupScreenState extends State<TossSetupScreen> {
  late String _tossWinner;
  String _winnerChoice = 'serve';
  late String _firstServer;
  bool _teamAStartsLeft = true;
  bool _allowExit = false, _leaving = false;
  late final String _setupId;
  VoidCallback? _resume;
  bool _startingMatch = false;

  String get _choice => _winnerChoice == 'side'
      ? 'Court side'
      : (_firstServer == _tossWinner ? 'Serve' : 'Receive');
  Map<String, dynamic> _draft() => {
    'version': 1,
    'stage': 'toss',
    'id': _setupId,
    'teamA': widget.teamA,
    'teamB': widget.teamB,
    'bestOf': widget.bestOf,
    'pointsPerSet': widget.pointsPerSet,
    'initialServer': _firstServer,
    'initialLeft': _teamAStartsLeft,
    'tossWinner': _tossWinner,
    'tossChoice': _choice,
    'a': 0,
    'b': 0,
    'set': 1,
    'aSets': 0,
    'bSets': 0,
    'server': _firstServer,
    'firstServer': _firstServer,
    'aStartsLeft': _teamAStartsLeft,
    'events': <String>[],
    'aTimeouts': <String>[],
    'bTimeouts': <String>[],
    'sets': <dynamic>[],
    'decidingTarget': null,
    'needsDecidingSetup': false,
    'decidingToss': null,
  };

  @override
  void initState() {
    super.initState();
    _tossWinner = widget.teamA;
    _firstServer = widget.teamA;
    if (widget.initialResult != null) {
      _tossWinner = widget.initialResult!.winner;
      _firstServer = widget.initialResult!.firstServer;
      _teamAStartsLeft = widget.initialResult!.teamAStartsLeft;
      _winnerChoice = widget.initialResult!.choice == 'Court side'
          ? 'side'
          : 'serve';
    }
    _setupId =
        widget.savedDraft?['id'] as String? ??
        DateTime.now().microsecondsSinceEpoch.toString();
    if (widget.savedDraft != null) {
      _tossWinner = widget.savedDraft!['tossWinner'] as String;
      _firstServer = widget.savedDraft!['initialServer'] as String;
      _teamAStartsLeft = widget.savedDraft!['initialLeft'] as bool;
      _winnerChoice = widget.savedDraft!['tossChoice'] == 'Court side'
          ? 'side'
          : 'serve';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      _resume = () {
        if (mounted) Navigator.of(context).popUntil((r) => r == route);
      };
      LiveMatchSession.resumeToss = _resume;
      LiveMatchSession.tossOpen.value = true;
    });
  }

  void _clearToss() {
    if (LiveMatchSession.resumeToss != _resume) return;
    LiveMatchSession.resumeToss = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (LiveMatchSession.resumeToss == null) {
        LiveMatchSession.tossOpen.value = false;
      }
    });
  }

  @override
  void dispose() {
    _clearToss();
    super.dispose();
  }

  Future<void> _leave(int index, {bool back = false}) async {
    if (_leaving || (index == 2 && !back)) return;
    _leaving = true;
    if (back && !widget.editing && !widget.decidingSet) {
      try {
        if (widget.savedDraft != null) {
          await MatchDraftRepository().clear();
        }
        if (!mounted) return;
        setState(() => _allowExit = true);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        _clearToss();
        AppShell.editNewMatch(
          context,
          NewMatchSetup(
            teamA: widget.teamA,
            teamB: widget.teamB,
            bestOf: widget.bestOf,
            pointsPerSet: widget.pointsPerSet,
          ),
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not go back. Your choices are still here.'),
            ),
          );
        }
      } finally {
        _leaving = false;
      }
      return;
    }
    if (widget.editing && back) {
      setState(() => _allowExit = true);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.of(context).pop();
      _leaving = false;
      return;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: const Text('Leave toss setup?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _setupOption(
              dialogContext,
              'Keep setting up',
              'Stay here and finish the toss.',
              Icons.casino_outlined,
              'stay',
            ),
            if (!widget.decidingSet && !widget.editing)
              _setupOption(
                dialogContext,
                'Save setup & leave',
                'Save your choices on this device and resume from the center button.',
                Icons.save_outlined,
                'save',
              ),
            _setupOption(
              dialogContext,
              widget.decidingSet || widget.editing
                  ? 'Return to live match'
                  : 'Discard setup',
              widget.decidingSet || widget.editing
                  ? 'Keep the match scores. The final-set toss still needs completing.'
                  : 'Discard these pre-match toss choices. No match result is recorded.',
              widget.decidingSet || widget.editing
                  ? Icons.arrow_back
                  : Icons.delete_outline,
              'exit',
            ),
          ],
        ),
        actions: const [],
      ),
    );
    if (!mounted) return;
    if (action == 'exit' || action == 'save') {
      try {
        if (action == 'save') {
          await MatchDraftRepository().save(_draft());
        } else if (widget.savedDraft != null) {
          await MatchDraftRepository().clear();
        }
        if (!mounted) return;
        setState(() => _allowExit = true);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        _clearToss();
        if (widget.decidingSet || widget.editing) {
          Navigator.of(context).pop();
        } else {
          AppShell.openTab(context, index);
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not leave setup. Your choices are still here.',
              ),
            ),
          );
        }
      }
    }
    _leaving = false;
  }

  Widget _setupOption(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    String action,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(16),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(
          icon,
          color: action == 'exit' ? const Color(0xFFFFA8AC) : AppTheme.primary,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          description,
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        onTap: () => Navigator.pop(context, action),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowExit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave(2, back: true);
      },
      child: GradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBrandHeader(
            showLiveBanner: false,
            onBack: () => _leave(2, back: true),
          ),
          bottomNavigationBar: RouteGlassFooter(
            selectedIndex: 2,
            onSelected: _leave,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.editing
                              ? 'Edit toss details'
                              : widget.decidingSet
                              ? 'Deciding-set toss'
                              : 'Toss setup',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      LeaveMatchButton(
                        onDiscard: _leaving
                            ? null
                            : () async {
                                if (widget.decidingSet || widget.editing) {
                                  setState(() => _allowExit = true);
                                  await WidgetsBinding.instance.endOfFrame;
                                  if (!mounted) return;
                                  final discard =
                                      LiveMatchSession.discardAndStartNew;
                                  if (discard != null) {
                                    _clearToss();
                                    await discard();
                                  }
                                  return;
                                }
                                if (widget.savedDraft != null) {
                                  await MatchDraftRepository().clear();
                                }
                                if (!mounted) return;
                                setState(() => _allowExit = true);
                                _clearToss();
                                await WidgetsBinding.instance.endOfFrame;
                                if (context.mounted) {
                                  AppShell.startNewMatch(context);
                                }
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.editing
                        ? 'Correct toss details. Scores, sets, and time-outs stay unchanged.'
                        : widget.decidingSet
                        ? 'Record the new toss, first serve, and court sides.'
                        : 'Record the toss result before Set 1 begins.',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 22),
                  LiquidGlassPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _TossLabel('Who won the toss?'),
                        const SizedBox(height: 12),
                        _TeamChoiceRow(
                          teamA: widget.teamA,
                          teamB: widget.teamB,
                          selected: _tossWinner,
                          onSelected: (team) => setState(() {
                            _tossWinner = team;
                            _firstServer = team;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  LiquidGlassPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _TossLabel('What did the toss winner choose?'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _TossChoice(
                              label: 'Serve / receive',
                              selected: _winnerChoice == 'serve',
                              onTap: () =>
                                  setState(() => _winnerChoice = 'serve'),
                            ),
                            _TossChoice(
                              label: 'Court side',
                              selected: _winnerChoice == 'side',
                              onTap: () =>
                                  setState(() => _winnerChoice = 'side'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _TossLabel(
                          _winnerChoice == 'serve'
                              ? 'Who serves first?'
                              : 'Which team begins on the left?',
                        ),
                        const SizedBox(height: 12),
                        _TeamChoiceRow(
                          teamA: widget.teamA,
                          teamB: widget.teamB,
                          selected: _winnerChoice == 'serve'
                              ? _firstServer
                              : (_teamAStartsLeft
                                    ? widget.teamA
                                    : widget.teamB),
                          onSelected: (team) => setState(() {
                            if (_winnerChoice == 'serve') {
                              _firstServer = team;
                            } else {
                              _teamAStartsLeft = team == widget.teamA;
                            }
                          }),
                        ),
                        const SizedBox(height: 14),
                        _TossLabel(
                          _winnerChoice == 'serve'
                              ? 'Which team begins on the left?'
                              : 'Who serves first?',
                        ),
                        const SizedBox(height: 12),
                        _TeamChoiceRow(
                          teamA: widget.teamA,
                          teamB: widget.teamB,
                          selected: _winnerChoice == 'serve'
                              ? (_teamAStartsLeft ? widget.teamA : widget.teamB)
                              : _firstServer,
                          onSelected: (team) => setState(() {
                            if (_winnerChoice == 'serve') {
                              _teamAStartsLeft = team == widget.teamA;
                            } else {
                              _firstServer = team;
                            }
                          }),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _winnerChoice == 'serve'
                              ? '$_tossWinner chose serve or receive. Court side is assigned to the other team.'
                              : '$_tossWinner chose the court side. The other team has serve or receive.',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _startMatch,
                      icon: const Icon(Icons.play_arrow),
                      label: Text(
                        widget.editing
                            ? 'Save toss changes'
                            : widget.decidingSet
                            ? 'Start deciding set'
                            : 'Start Set 1',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: const Color(0xFF041529),
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startMatch() async {
    if (_startingMatch) return;
    _startingMatch = true;
    try {
      setState(() => _allowExit = true);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _clearToss();
      if (widget.onComplete != null) {
        widget.onComplete!(
          TossResult(
            winner: _tossWinner,
            choice: _winnerChoice == 'side'
                ? 'Court side'
                : (_firstServer == _tossWinner ? 'Serve' : 'Receive'),
            firstServer: _firstServer,
            teamAStartsLeft: _teamAStartsLeft,
          ),
        );
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LiveMatchScreen(
            teamA: widget.teamA,
            teamB: widget.teamB,
            bestOf: widget.bestOf,
            pointsPerSet: widget.pointsPerSet,
            firstServer: _firstServer,
            teamAStartsLeft: _teamAStartsLeft,
            tossWinner: _tossWinner,
            askRotation: true,
            draft: widget.savedDraft == null
                ? null
                : {..._draft(), 'stage': 'live'},
            tossChoice: _winnerChoice == 'side'
                ? 'Court side'
                : (_firstServer == _tossWinner ? 'Serve' : 'Receive'),
          ),
        ),
      );
    } finally {
      _startingMatch = false;
    }
  }
}

class TossResult {
  final String winner, choice, firstServer;
  final bool teamAStartsLeft;

  const TossResult({
    required this.winner,
    required this.choice,
    required this.firstServer,
    required this.teamAStartsLeft,
  });
}

class _TossLabel extends StatelessWidget {
  final String text;

  const _TossLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppTheme.textPrimary,
        fontWeight: FontWeight.w700,
        fontSize: 17,
      ),
    );
  }
}

class _TeamChoiceRow extends StatelessWidget {
  final String teamA;
  final String teamB;
  final String selected;
  final ValueChanged<String> onSelected;

  const _TeamChoiceRow({
    required this.teamA,
    required this.teamB,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TossChoice(
            label: teamA,
            selected: selected == teamA,
            onTap: () => onSelected(teamA),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TossChoice(
            label: teamB,
            selected: selected == teamB,
            onTap: () => onSelected(teamB),
          ),
        ),
      ],
    );
  }
}

class _TossChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TossChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withValues(alpha: 0.9)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppTheme.primary
                : Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? const Color(0xFF041529) : AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
