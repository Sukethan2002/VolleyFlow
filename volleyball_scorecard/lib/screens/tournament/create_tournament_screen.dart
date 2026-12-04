import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/app_shell.dart';
import '../../data/team_repository.dart';
import '../../data/tournament_repository.dart';
import '../../models/team.dart';
import '../../models/tournament.dart';
import '../../widgets/app_brand_header.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/liquid_glass_panel.dart';
import '../../widgets/tournament_team_field.dart';
import '../../widgets/keyboard_support.dart';

class CreateTournamentScreen extends StatefulWidget {
  const CreateTournamentScreen({super.key});
  @override
  State<CreateTournamentScreen> createState() => _CreateTournamentScreenState();
}

class _CreateTournamentScreenState extends State<CreateTournamentScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _count = TextEditingController(text: '4');
  final _venue = TextEditingController();
  int _teamCount = 4;
  bool _random = true, _busy = false;
  final List<String> _names = List.filled(64, '');
  List<Team> _teams = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTeams();
  }

  Future<void> _loadTeams() async {
    try {
      final teams = await TeamRepository().getAll();
      if (mounted) setState(() => _teams = teams);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Could not load saved teams. You can still enter names.',
        );
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    _venue.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_busy || !_form.currentState!.validate()) return;
    final cleanNames = _names
        .take(_teamCount)
        .map((s) => s.trim().replaceAll(RegExp(r'\s+'), ' '))
        .toList();
    if (_random &&
        cleanNames.map(TeamRepository.normalize).toSet().length != _teamCount) {
      setState(() => _error = 'Each team must have a different name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final slots = List.generate(
        _teamCount,
        (i) => TournamentSlot('slot-$i', _random ? cleanNames[i] : null),
      );
      if (_random) slots.shuffle(Random.secure());
      final now = DateTime.now();
      final tournament = Tournament(
        id: 'tournament-${now.microsecondsSinceEpoch}',
        name: _name.text.trim(),
        venue: _venue.text.trim(),
        createdAt: now,
        randomDraw: _random,
        slots: slots,
      );
      if (_random) await TeamRepository().ensureTeams(cleanNames);
      await TournamentRepository().save(tournament);
      if (mounted) Navigator.pop(context, tournament);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not save the tournament. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => GradientBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBrandHeader(onBack: () => Navigator.maybePop(context)),
      bottomNavigationBar: const RouteGlassFooter(selectedIndex: 4),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Create tournament',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Knockout · Winners advance to the final'),
                    const SizedBox(height: 20),
                    LiquidGlassPanel(
                      child: Column(
                        children: [
                          TextFormField(
                            scrollPadding: KeyboardSupport.scrollPadding,
                            controller: _name,
                            maxLength: 100,
                            decoration: const InputDecoration(
                              labelText: 'Tournament name',
                            ),
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? 'Enter a tournament name.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            scrollPadding: KeyboardSupport.scrollPadding,
                            controller: _count,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Number of teams',
                              helperText:
                                  '2–64 teams · Byes are added automatically',
                            ),
                            validator: (v) {
                              final n = int.tryParse(v ?? '');
                              return n == null || n < 2 || n > 64
                                  ? 'Enter 2–64 teams.'
                                  : null;
                            },
                            onChanged: (v) {
                              final n = int.tryParse(v);
                              if (n != null && n >= 2 && n <= 64) {
                                setState(() => _teamCount = n);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    LiquidGlassPanel(
                      child: TextFormField(
                        scrollPadding: KeyboardSupport.scrollPadding,
                        key: const ValueKey('tournament-venue'),
                        controller: _venue,
                        maxLength: 150,
                        decoration: const InputDecoration(
                          labelText: 'Tournament venue',
                          hintText: 'Court or ground name',
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter a tournament venue.'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    LiquidGlassPanel(
                      padding: EdgeInsets.zero,
                      child: RadioGroup<bool>(
                        groupValue: _random,
                        onChanged: (value) {
                          if (!_busy) setState(() => _random = value!);
                        },
                        child: Column(
                          children: [
                            RadioListTile<bool>(
                              value: true,
                              enabled: !_busy,
                              title: const Text('Random draw'),
                              subtitle: const Text(
                                'Enter teams, then shuffle the draw once.',
                              ),
                            ),
                            RadioListTile<bool>(
                              value: false,
                              enabled: !_busy,
                              title: const Text('A, B, C slots'),
                              subtitle: const Text(
                                'Create the draw, then assign teams to each slot.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_random) ...[
                      const SizedBox(height: 20),
                      LiquidGlassPanel(
                        child: Column(
                          children: [
                            for (var i = 0; i < _teamCount; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TournamentTeamField(
                                  key: ValueKey(i),
                                  label: 'Team ${i + 1}',
                                  initial: _names[i],
                                  teams: _teams,
                                  excludedTeams: [
                                    for (var j = 0; j < _teamCount; j++)
                                      if (j != i) _names[j],
                                  ],
                                  onChanged: (v) => setState(() {
                                    _names[i] = v;
                                    _error = null;
                                  }),
                                  validator: (v) => (v ?? '').trim().isEmpty
                                      ? 'Enter a team name.'
                                      : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Color(0xFFFFA8AC)),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _create,
                        icon: const Icon(Icons.account_tree_outlined),
                        label: Text(_busy ? 'Saving…' : 'Create knockout draw'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
