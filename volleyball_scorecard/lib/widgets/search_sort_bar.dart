import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'glass_match_dialog.dart';
import 'keyboard_support.dart';

class SearchSortBar extends StatefulWidget {
  final String hint, selected;
  final List<String> options, filters;
  final ValueChanged<String> onSearch, onSort;
  final String? filter;
  final ValueChanged<String>? onFilter;
  const SearchSortBar({
    super.key,
    required this.hint,
    required this.selected,
    required this.options,
    required this.onSearch,
    required this.onSort,
    this.filter,
    this.filters = const [],
    this.onFilter,
  });
  @override
  State<SearchSortBar> createState() => _SearchSortBarState();
}

class _SearchSortBarState extends State<SearchSortBar> {
  final _controller = TextEditingController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _choose(bool filtering) async {
    final options = filtering ? widget.filters : widget.options;
    final selected = filtering ? widget.filter : widget.selected;
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => GlassMatchDialog(
        title: Text(filtering ? 'Filter' : 'Sort by'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...options.map(
              (option) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(option),
                selected: option == selected,
                selectedColor: AppTheme.primary,
                trailing: option == selected
                    ? const Icon(Icons.check_circle, color: AppTheme.primary)
                    : null,
                onTap: () => Navigator.pop(dialogContext, option),
              ),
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
    if (!mounted || value == null || !options.contains(value)) return;
    if (filtering) {
      widget.onFilter?.call(value);
    } else {
      widget.onSort(value);
    }
  }

  void _clear() {
    _controller.clear();
    widget.onSearch('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final activeFilter =
        widget.filter != null &&
        widget.filters.isNotEmpty &&
        widget.filter != widget.filters.first;
    final activeSort =
        widget.options.isNotEmpty && widget.selected != widget.options.first;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 540;
        Widget action(bool filtering) {
          final title = filtering ? 'Filter' : 'Sort';
          final value = filtering ? widget.filter : widget.selected;
          final color = (filtering ? activeFilter : activeSort)
              ? AppTheme.primary
              : AppTheme.textPrimary;
          final icon = filtering ? Icons.filter_list : Icons.sort_rounded;
          if (compact) {
            return IconButton.outlined(
              tooltip: '$title: $value',
              onPressed: () => _choose(filtering),
              icon: Icon(icon, size: 20),
              style: IconButton.styleFrom(
                foregroundColor: color,
                minimumSize: const Size(44, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
              ),
            );
          }
          return Tooltip(
            message: '$title: $value',
            child: OutlinedButton.icon(
              onPressed: () => _choose(filtering),
              icon: Icon(icon, size: 19),
              label: Text(title),
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                minimumSize: const Size(0, 48),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    scrollPadding: KeyboardSupport.scrollPadding,
                    controller: _controller,
                    onChanged: (value) {
                      widget.onSearch(value);
                      setState(() {});
                    },
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Search',
                      hintText: widget.hint,
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppTheme.primary,
                      ),
                      suffixIcon: _controller.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: _clear,
                              icon: const Icon(Icons.close),
                            ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.filter != null && widget.onFilter != null) ...[
                  const SizedBox(width: 8),
                  action(true),
                ],
                const SizedBox(width: 8),
                action(false),
              ],
            ),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  [
                    if (widget.filter != null) 'Filter: ${widget.filter}',
                    'Sort: ${widget.selected}',
                  ].join(' · '),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                if (_controller.text.isNotEmpty || activeFilter || activeSort)
                  TextButton(
                    onPressed: () {
                      _clear();
                      if (widget.filters.isNotEmpty) {
                        widget.onFilter?.call(widget.filters.first);
                      }
                      if (widget.options.isNotEmpty) {
                        widget.onSort(widget.options.first);
                      }
                    },
                    child: const Text('Reset'),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
