import 'package:flutter/material.dart';
import '../data/team_repository.dart';
import '../models/team.dart';
import 'frosted_popup_surface.dart';
import 'keyboard_support.dart';

class TournamentTeamField extends StatelessWidget {
  final String label, initial;
  final List<Team> teams;
  final Iterable<String> excludedTeams;
  final ValueChanged<String> onChanged;
  final String? Function(String?)? validator;
  const TournamentTeamField({
    super.key,
    required this.label,
    this.initial = '',
    required this.teams,
    this.excludedTeams = const [],
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final excluded = excludedTeams
        .map(TeamRepository.normalize)
        .where((name) => name.isNotEmpty)
        .toSet();
    final exclusionKey = excluded.toList()..sort();
    return Autocomplete<String>(
      // Recompute cached options when another field reserves or releases a team.
      // The current field's own value is excluded from this key by its caller.
      key: ValueKey(exclusionKey.join('\u0000')),
      initialValue: TextEditingValue(text: initial),
      optionsBuilder: (value) {
        final query = TeamRepository.normalize(value.text);
        return teams
            .where(
              (t) =>
                  !excluded.contains(TeamRepository.normalize(t.name)) &&
                  TeamRepository.normalize(t.name).contains(query),
            )
            .map((t) => t.name);
      },
      onSelected: onChanged,
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          TextFormField(
            scrollPadding: KeyboardSupport.scrollPadding,
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            maxLength: 200,
            validator: validator,
            decoration: InputDecoration(
              labelText: label,
              counterText: '',
              hintText: 'Search or add a team',
            ),
          ),
      optionsViewBuilder: (context, select, options) => Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: 180,
            maxWidth: (MediaQuery.sizeOf(context).width - 80).clamp(200, 360),
          ),
          child: FrostedPopupSurface(
            padding: EdgeInsets.zero,
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: options
                  .map(
                    (name) =>
                        ListTile(title: Text(name), onTap: () => select(name)),
                  )
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }
}
