import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/keyboard_support.dart';
import '../widgets/liquid_glass_panel.dart';
import '../widgets/frosted_popup_surface.dart';
import 'toss_setup_screen.dart';
import '../data/team_repository.dart';

class NewMatchSetup {
  final String teamA, teamB;
  final int bestOf, pointsPerSet;

  const NewMatchSetup({
    required this.teamA,
    required this.teamB,
    required this.bestOf,
    required this.pointsPerSet,
  });
}

class NewMatchScreen extends StatefulWidget {
  final NewMatchSetup? initialSetup;
  const NewMatchScreen({super.key, this.initialSetup});

  @override
  State<NewMatchScreen> createState() => _NewMatchScreenState();
}

class _NewMatchScreenState extends State<NewMatchScreen> {
  final _teamAController = TextEditingController();
  final _teamBController = TextEditingController();
  int _bestOf = 3;
  int _pointsPerSet = 25;
  bool _savingTeams = false;

  @override
  void initState() {
    super.initState();
    final setup = widget.initialSetup;
    if (setup != null) {
      _teamAController.text = setup.teamA;
      _teamBController.text = setup.teamB;
      _bestOf = setup.bestOf;
      _pointsPerSet = setup.pointsPerSet;
    }
  }

  @override
  void dispose() {
    _teamAController.dispose();
    _teamBController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'New Match',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Set up the teams and match rules before you start scoring.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 22),
          LiquidGlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel('Teams'),
                const SizedBox(height: 12),
                _TeamField(
                  label: 'Team A',
                  hint: 'Search or add a team',
                  icon: Icons.groups_outlined,
                  controller: _teamAController,
                  otherController: _teamBController,
                ),
                const SizedBox(height: 12),
                _TeamField(
                  label: 'Team B',
                  hint: 'Search or add a team',
                  icon: Icons.groups_outlined,
                  controller: _teamBController,
                  otherController: _teamAController,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LiquidGlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel('Match format'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _GlassChoice(
                      label: 'Best of 3',
                      selected: _bestOf == 3,
                      onTap: () => setState(() => _bestOf = 3),
                    ),
                    _GlassChoice(
                      label: 'Best of 5',
                      selected: _bestOf == 5,
                      onTap: () => setState(() => _bestOf = 5),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const _SectionLabel('Points per normal set'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _SelectedTarget(points: _pointsPerSet),
                    OutlinedButton.icon(
                      onPressed: _showMorePoints,
                      icon: const Icon(Icons.expand_more),
                      label: const Text('More'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimary,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.24),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _bestOf == 5
                      ? 'Set 5 uses ${_pointsPerSet >= 20 ? 15 : _pointsPerSet} points and requires a new toss. Win by two.'
                      : 'Set 3 requires a new toss. Keep $_pointsPerSet points or reduce the target before it starts.',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _savingTeams ? null : _continueToToss,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Continue to toss setup'),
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
    );
  }

  void _showMorePoints() {
    FocusManager.instance.primaryFocus?.unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: FrostedPopupSurface(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionLabel('Choose points per set'),
                    const SizedBox(height: 12),
                    ...[20, 15, 10].map(
                      (points) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '$points points',
                          style: const TextStyle(color: AppTheme.textPrimary),
                        ),
                        trailing: _pointsPerSet == points
                            ? const Icon(
                                Icons.check_circle,
                                color: AppTheme.primary,
                              )
                            : null,
                        onTap: () {
                          setState(() => _pointsPerSet = points);
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _continueToToss() async {
    if (_savingTeams) return;
    final teamA = _teamAController.text.trim();
    final teamB = _teamBController.text.trim();

    if (teamA.isEmpty || teamB.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter both team names to continue.')),
      );
      return;
    }
    if (TeamRepository.normalize(teamA) == TeamRepository.normalize(teamB)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose two different teams.')),
      );
      return;
    }

    setState(() => _savingTeams = true);
    try {
      await TeamRepository().ensureTeams([teamA, teamB]);
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingTeams = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save teams. Please try again.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _savingTeams = false);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TossSetupScreen(
          teamA: teamA,
          teamB: teamB,
          bestOf: _bestOf,
          pointsPerSet: _pointsPerSet,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppTheme.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SelectedTarget extends StatelessWidget {
  final int points;

  const _SelectedTarget({required this.points});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        '$points points',
        style: const TextStyle(
          color: Color(0xFF041529),
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }
}

class _TeamField extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final TextEditingController otherController;

  const _TeamField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.otherController,
  });

  @override
  State<_TeamField> createState() => _TeamFieldState();
}

class _TeamFieldState extends State<_TeamField> {
  final _focusNode = FocusNode();
  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<String>(
        textEditingController: widget.controller,
        focusNode: _focusNode,
        optionsBuilder: (value) async {
          final query = TeamRepository.normalize(value.text);
          if (query.isEmpty) return const <String>[];
          try {
            final teams = await TeamRepository().includeMatchTeams();
            return teams
                .where(
                  (team) =>
                      TeamRepository.normalize(team.name).contains(query) &&
                      TeamRepository.normalize(team.name) !=
                          TeamRepository.normalize(widget.otherController.text),
                )
                .map((team) => team.name);
          } catch (_) {
            return const <String>[];
          }
        },
        onSelected: (_) => _focusNode.unfocus(),
        optionsViewBuilder: (context, select, options) {
          final names = options.toList();
          return Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: constraints.maxWidth,
              child: Material(
                color: Colors.transparent,
                child: FrostedPopupSurface(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: names.length,
                      itemBuilder: (context, index) {
                        final highlighted =
                            AutocompleteHighlightedOption.of(context) == index;
                        return ListTile(
                          leading: const Icon(
                            Icons.groups_outlined,
                            color: AppTheme.primary,
                          ),
                          title: Text(
                            names[index],
                            style: const TextStyle(color: AppTheme.textPrimary),
                          ),
                          tileColor: highlighted
                              ? AppTheme.primary.withValues(alpha: 0.16)
                              : null,
                          onTap: () => select(names[index]),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        fieldViewBuilder: (context, controller, focusNode, submit) =>
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => TextField(
                scrollPadding: KeyboardSupport.scrollPadding,
                controller: controller,
                focusNode: focusNode,
                onSubmitted: (_) => submit(),
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: widget.label,
                  hintText: widget.hint,
                  labelStyle: const TextStyle(color: AppTheme.textSecondary),
                  hintStyle: const TextStyle(color: AppTheme.textSecondary),
                  prefixIcon: Icon(widget.icon, color: AppTheme.primary),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear ${widget.label}',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            controller.clear();
                            focusNode.requestFocus();
                          },
                        ),
                  filled: true,
                  fillColor: Colors.black.withValues(alpha: 0.12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppTheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
      ),
    );
  }
}

class _GlassChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GlassChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppTheme.primary
                : Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF041529) : AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
