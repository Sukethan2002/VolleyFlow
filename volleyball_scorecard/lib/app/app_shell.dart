import 'package:flutter/material.dart';

import '../screens/new_match_screen.dart';
import '../screens/past_matches_screen.dart';
import '../screens/teams_screen.dart';
import '../screens/rankings_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_background.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/liquid_glass_panel.dart';
import '../widgets/glass_navigation_surface.dart';
import '../logic/live_match_session.dart';
import '../data/match_draft_repository.dart';
import '../screens/live_match_screen.dart';
import '../screens/toss_setup_screen.dart';
import '../screens/tournament/tournaments_screen.dart';

class AppShell extends StatefulWidget {
  static final navigationKey = GlobalKey<_AppShellState>();
  static final browserKey = GlobalKey<_AppShellState>();
  static void resetNewMatchSetup() {
    navigationKey.currentState?._startNew();
  }

  static void editNewMatch(BuildContext context, NewMatchSetup setup) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    navigationKey.currentState?._editNewMatch(setup);
  }

  static void startNewMatch(BuildContext context) {
    LiveMatchSession.browserRoute = null;
    Navigator.of(context).popUntil((route) => route.isFirst);
    navigationKey.currentState?._startNew();
  }

  static void openTab(BuildContext context, int index) {
    if (LiveMatchSession.browserRoute != null) {
      if (index == 2) {
        (LiveMatchSession.resumeToss ?? LiveMatchSession.resume)?.call();
        return;
      }
      Navigator.of(
        context,
      ).popUntil((route) => route == LiveMatchSession.browserRoute);
      browserKey.currentState?._selectTab(index);
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    navigationKey.currentState?._selectTab(index);
  }

  final int initialIndex;
  final bool liveBrowser;
  const AppShell({super.key, this.initialIndex = 2, this.liveBrowser = false});

  @override
  State<AppShell> createState() => _AppShellState();
}

class RouteGlassFooter extends StatelessWidget {
  final int selectedIndex;
  final Future<bool> Function()? canLeave;
  final ValueChanged<int>? onSelected;
  const RouteGlassFooter({
    super.key,
    required this.selectedIndex,
    this.canLeave,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GlassFooterNavigation(
      selectedIndex: selectedIndex,
      onSelected: (index) async {
        if (onSelected != null) {
          onSelected!(index);
          return;
        }
        if (canLeave != null && !await canLeave!()) return;
        if (context.mounted) AppShell.openTab(context, index);
      },
    );
  }
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 2;
  int _newMatchVersion = 0;
  NewMatchSetup? _newMatchSetup;
  void _editNewMatch(NewMatchSetup setup) {
    setState(() {
      _selectedIndex = 2;
      _newMatchSetup = setup;
      _newMatchVersion++;
    });
  }

  void _startNew() {
    setState(() {
      _selectedIndex = 2;
      _newMatchSetup = null;
      _newMatchVersion++;
    });
  }

  bool _openingDraft = false;
  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    LiveMatchSession.score.addListener(_sessionChanged);
    LiveMatchSession.tossOpen.addListener(_sessionChanged);
    MatchDraftRepository.available.addListener(_sessionChanged);
    _checkDraft();
  }

  Future<void> _checkDraft() async {
    try {
      await MatchDraftRepository().load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load the saved draft.')),
        );
      }
    }
  }

  Future<void> _resumeDraft() async {
    if (_openingDraft) return;
    _openingDraft = true;
    try {
      final draft = await MatchDraftRepository().load();
      if (!mounted || draft == null) return;
      final Widget screen = draft['stage'] == 'toss'
          ? TossSetupScreen.fromDraft(draft)
          : LiveMatchScreen.fromDraft(draft);
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => screen));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the draft. It has not been deleted.'),
          ),
        );
      }
    } finally {
      _openingDraft = false;
    }
  }

  void _sessionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LiveMatchSession.score.removeListener(_sessionChanged);
    LiveMatchSession.tossOpen.removeListener(_sessionChanged);
    MatchDraftRepository.available.removeListener(_sessionChanged);
    if (widget.liveBrowser) LiveMatchSession.browserRoute = null;
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == 2 && LiveMatchSession.tossOpen.value) {
      LiveMatchSession.resumeToss?.call();
      return;
    }
    if (index == 2 && LiveMatchSession.score.value != null) {
      LiveMatchSession.resume?.call();
      return;
    }
    if (index == 2 && MatchDraftRepository.available.value) {
      _resumeDraft();
      return;
    }
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.liveBrowser) {
      LiveMatchSession.browserRoute = ModalRoute.of(context);
    }
    final pages = [
      const TeamsScreen(),
      const PastMatchesScreen(),
      MatchDraftRepository.available.value
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: LiquidGlassPanel(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.restore_rounded,
                        size: 42,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Match draft saved',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Resume your scores, set progress, time-outs, and toss details.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _resumeDraft,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Resume saved match'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : NewMatchScreen(
              key: ValueKey(_newMatchVersion),
              initialSetup: _newMatchSetup,
            ),
      const RankingsScreen(),
      const TournamentsScreen(),
    ];

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const AppBrandHeader(),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(children: [Expanded(child: pages[_selectedIndex])]),
            ),
          ),
        ),
        bottomNavigationBar: GlassFooterNavigation(
          selectedIndex: _selectedIndex,
          onSelected: _selectTab,
        ),
      ),
    );
  }
}

class GlassFooterNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const GlassFooterNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LiveMatchSession.score,
        LiveMatchSession.tossOpen,
        MatchDraftRepository.available,
      ]),
      builder: (context, _) => _buildFooter(context),
    );
  }

  Widget _buildFooter(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }
    final toss = LiveMatchSession.tossOpen.value;
    final live = LiveMatchSession.score.value != null;
    final draft = !live && MatchDraftRepository.available.value;
    final extraLabelHeight =
        (MediaQuery.textScalerOf(context).scale(11) - 11).clamp(
          0.0,
          double.infinity,
        ) *
        1.5;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SizedBox(
              height: 104 + extraLabelHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  const Positioned.fill(child: GlassNavigationSurface()),
                  Positioned(
                    top: 26,
                    left: 0,
                    right: 0,
                    child: SizedBox(
                      height: 64,
                      child: Row(
                        children: [
                          Expanded(
                            child: _GlassNavItem(
                              icon: Icons.groups_outlined,
                              label: 'Teams',
                              selected: selectedIndex == 0,
                              onTap: () => onSelected(0),
                            ),
                          ),
                          Expanded(
                            child: _GlassNavItem(
                              icon: Icons.history,
                              label: 'Matches',
                              selected: selectedIndex == 1,
                              onTap: () => onSelected(1),
                            ),
                          ),
                          const Expanded(child: SizedBox()),
                          Expanded(
                            child: _GlassNavItem(
                              icon: Icons.leaderboard_outlined,
                              label: 'Rankings',
                              selected: selectedIndex == 3,
                              onTap: () => onSelected(3),
                            ),
                          ),
                          Expanded(
                            child: _GlassNavItem(
                              icon: Icons.emoji_events_outlined,
                              label: 'Tournaments',
                              selected: selectedIndex == 4,
                              onTap: () => onSelected(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    child: Semantics(
                      button: true,
                      label: toss
                          ? 'Return to toss setup'
                          : live
                          ? 'Return to live match'
                          : draft
                          ? 'Resume saved match'
                          : 'New Match',
                      child: InkWell(
                        onTap: () => onSelected(2),
                        borderRadius: BorderRadius.circular(30),
                        child: Column(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: draft
                                      ? const [
                                          Color(0xFFFFDB9B),
                                          Color(0xFFBD883F),
                                        ]
                                      : const [
                                          Color(0xFF11D8F1),
                                          Color(0xFF126DFA),
                                        ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        (draft
                                                ? const Color(0xFFFFCA76)
                                                : AppTheme.primary)
                                            .withValues(alpha: 0.35),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(
                                toss
                                    ? Icons.casino_outlined
                                    : draft
                                    ? Icons.restore_rounded
                                    : live
                                    ? Icons.sports_volleyball
                                    : Icons.add,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              toss
                                  ? 'Toss setup'
                                  : live
                                  ? 'Live Match'
                                  : draft
                                  ? 'Resume'
                                  : 'New Match',
                              style: TextStyle(
                                color: selectedIndex == 2
                                    ? const Color(0xFF54E4FF)
                                    : AppTheme.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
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
}

class _GlassNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GlassNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFF54E4FF) : const Color(0xFFD0E1EE);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color,
              size: 24,
              shadows: selected
                  ? [
                      Shadow(
                        color: color.withValues(alpha: 0.65),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
