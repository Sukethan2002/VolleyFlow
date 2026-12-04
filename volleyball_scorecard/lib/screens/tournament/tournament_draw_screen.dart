import 'package:flutter/material.dart';
import '../../widgets/keyboard_support.dart';
import '../../app/app_shell.dart';
import '../../data/team_repository.dart';
import '../../data/tournament_repository.dart';
import '../../logic/fixture_generator.dart';
import '../../models/fixture.dart';
import '../../models/tournament.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_brand_header.dart';
import '../../widgets/glass_match_dialog.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/liquid_glass_panel.dart';
import '../../widgets/tournament_team_field.dart';
import '../../widgets/tournament_bracket_tree.dart';

class TournamentDrawScreen extends StatefulWidget {
  final Tournament tournament;
  const TournamentDrawScreen({super.key, required this.tournament});
  @override
  State<TournamentDrawScreen> createState() => _TournamentDrawScreenState();
}

class _TournamentDrawScreenState extends State<TournamentDrawScreen> {
  late Tournament _tournament = widget.tournament;
  bool _busy = false;
  bool _treeView = false;
  String? _error;

  Future<bool> _save(Tournament value) async {
    if (_busy) return false;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      value.validate();
      await TeamRepository().ensureTeams(
        value.slots.map((s) => s.name).whereType<String>(),
      );
      await TournamentRepository().save(value);
      if (mounted) setState(() => _tournament = value);
      return true;
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save changes. Please try again.');
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _team({int? index}) async {
    if (_busy) return;
    try {
      final teams = await TeamRepository().getAll();
      if (!mounted) return;
      final adding = index == null;
      var name = adding ? '' : (_tournament.slots[index].name ?? '');
      final form = GlobalKey<FormState>();
      final chosen = await showDialog<String>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: Text(
            adding ? 'Add team to draw?' : 'Assign slot ${slotLabel(index)}',
          ),
          subtitle: adding
              ? 'Existing slots stay in order. The bracket is rebuilt, byes are recalculated and all match dates are cleared.'
              : 'This name updates everywhere this slot appears.',
          content: Form(
            key: form,
            child: TournamentTeamField(
              label: adding && !_tournament.randomDraw
                  ? 'Team name (optional)'
                  : 'Team name',
              initial: name,
              teams: teams,
              excludedTeams: [
                for (var i = 0; i < _tournament.slots.length; i++)
                  if (i != index && _tournament.slots[i].name != null)
                    _tournament.slots[i].name!,
              ],
              onChanged: (v) => name = v,
              validator: (v) {
                final clean = (v ?? '').trim();
                if (clean.isEmpty) {
                  return adding && !_tournament.randomDraw
                      ? null
                      : 'Enter a team name.';
                }
                for (var i = 0; i < _tournament.slots.length; i++) {
                  if (i != index &&
                      _tournament.slots[i].name != null &&
                      TeamRepository.normalize(_tournament.slots[i].name!) ==
                          TeamRepository.normalize(clean)) {
                    return 'This team already has a slot.';
                  }
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(
                    dialogContext,
                    name.trim().replaceAll(RegExp(r'\s+'), ' '),
                  );
                }
              },
              child: Text(adding ? 'Add & update draw' : 'Save team'),
            ),
          ],
        ),
      );
      if (chosen == null || !mounted) return;
      final slots = [..._tournament.slots];
      if (adding) {
        slots.add(
          TournamentSlot(
            'slot-${DateTime.now().microsecondsSinceEpoch}',
            chosen.isEmpty ? null : chosen,
          ),
        );
      } else {
        slots[index] = TournamentSlot(slots[index].id, chosen);
      }
      await _save(
        _tournament.copyWith(slots: slots, dates: adding ? {} : null),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load teams. Please try again.');
      }
    }
  }

  Future<void> _editVenue() async {
    var venue = _tournament.venue;
    final form = GlobalKey<FormState>();
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: const Text('Tournament venue'),
        content: Form(
          key: form,
          child: TextFormField(
            scrollPadding: KeyboardSupport.scrollPadding,
            initialValue: venue,
            maxLength: 150,
            decoration: const InputDecoration(
              labelText: 'Venue',
              hintText: 'Court or ground name',
            ),
            onChanged: (value) => venue = value,
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Enter a venue.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, venue.trim());
              }
            },
            child: const Text('Save venue'),
          ),
        ],
      ),
    );
    if (chosen != null && mounted) {
      await _save(_tournament.copyWith(venue: chosen));
    }
  }

  Future<void> _date(Fixture fixture) async {
    final form = GlobalKey<FormState>();
    var date =
        _tournament.dates[fixture.id] ?? DateUtils.dateOnly(DateTime.now());
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: Text('Match ${fixture.number} date'),
        content: Form(
          key: form,
          child: InputDatePickerFormField(
            firstDate: DateTime(2000),
            lastDate: DateTime(2100, 12, 31),
            initialDate: date,
            onDateSaved: (v) => date = v,
            fieldLabelText: 'Match date',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          if (_tournament.dates.containsKey(fixture.id))
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'remove'),
              child: const Text('Remove date'),
            ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                form.currentState!.save();
                Navigator.pop(dialogContext, 'save');
              }
            },
            child: const Text('Save date'),
          ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    if (selected == 'remove' &&
        !await _confirm(
          'Remove match date?',
          'Match ${fixture.number} will become unscheduled.',
          'Remove date',
        )) {
      return;
    }
    if (!mounted) return;
    final dates = {..._tournament.dates};
    if (selected == 'remove') {
      dates.remove(fixture.id);
    } else {
      dates[fixture.id] = DateUtils.dateOnly(date);
    }
    await _save(_tournament.copyWith(dates: dates));
  }

  Future<bool> _confirm(String title, String content, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => GlassMatchDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB62C49),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _delete() async {
    if (!await _confirm(
          'Delete tournament?',
          'This deletes ${_tournament.name}, its team assignments, draw and match dates. Your Teams list and past matches stay saved.',
          'Delete tournament',
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await TournamentRepository().delete(_tournament.id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not delete the tournament.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rounds = knockoutDraw(_tournament);
    final byes = rounds.first.where((f) => f.isBye).length;
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBrandHeader(onBack: () => Navigator.maybePop(context)),
        bottomNavigationBar: const RouteGlassFooter(selectedIndex: 4),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          _tournament.name,
                          style: const TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete tournament',
                        onPressed: _busy ? null : _delete,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFFFA8AC),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Format: Knockout',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_tournament.slots.length} teams · $byes ${byes == 1 ? 'bye' : 'byes'}',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _tournament.venue.isEmpty
                              ? 'Venue not set'
                              : _tournament.venue,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit tournament venue',
                        onPressed: _busy ? null : _editVenue,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy || _tournament.slots.length >= 64
                            ? null
                            : () => _team(),
                        icon: const Icon(Icons.group_add_outlined),
                        label: const Text('Add team'),
                      ),
                      if (_busy)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(),
                        ),
                    ],
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Color(0xFFFFA8AC)),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Matches'),
                        avatar: const Icon(Icons.view_list_outlined, size: 18),
                        selected: !_treeView,
                        onSelected: (_) => setState(() => _treeView = false),
                      ),
                      ChoiceChip(
                        label: const Text('Bracket tree'),
                        avatar: const Icon(
                          Icons.account_tree_outlined,
                          size: 18,
                        ),
                        selected: _treeView,
                        onSelected: (_) => setState(() => _treeView = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_treeView)
                    TournamentBracketTree(
                      tournament: _tournament,
                      onSchedule: _busy ? null : _date,
                    )
                  else ...[
                    const Text(
                      'Team slots',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap a slot to assign or change its team.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    LiquidGlassPanel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < _tournament.slots.length; i++)
                            ListTile(
                              title: Text(
                                '${slotLabel(i)} · ${_tournament.slots[i].name ?? 'Assign team'}',
                              ),
                              trailing: const Icon(
                                Icons.edit_outlined,
                                size: 19,
                              ),
                              onTap: _busy ? null : () => _team(index: i),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    for (var r = 0; r < rounds.length; r++) ...[
                      Text(
                        r == rounds.length - 1
                            ? 'Final'
                            : rounds[r].length == 2
                            ? 'Semifinals'
                            : rounds[r].length == 4
                            ? 'Quarterfinals'
                            : 'Round ${r + 1}',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final f in rounds[r])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: LiquidGlassPanel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  f.isBye
                                      ? 'Automatic advance · Bye'
                                      : 'Match ${f.number}',
                                  style: const TextStyle(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  entrantName(_tournament, f.first),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (!f.isBye) ...[
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Text(
                                      'vs',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    entrantName(_tournament, f.second!),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextButton.icon(
                                    onPressed: _busy ? null : () => _date(f),
                                    icon: const Icon(
                                      Icons.calendar_month_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _tournament.dates[f.id] == null
                                          ? 'Add date (optional)'
                                          : MaterialLocalizations.of(
                                              context,
                                            ).formatMediumDate(
                                              _tournament.dates[f.id]!,
                                            ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
