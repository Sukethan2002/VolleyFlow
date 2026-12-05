import 'package:flutter/material.dart';
import '../app/app_shell.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/gradient_background.dart';
import '../widgets/liquid_glass_panel.dart';

class HowToUseScreen extends StatelessWidget {
  const HowToUseScreen({super.key});

  static const _sections = <({IconData icon, String title, List<String> steps})>[
    (
      icon: Icons.add_circle_outline,
      title: 'Start a match',
      steps: [
        'Open New Match. Search for saved teams or enter new team names.',
        'Choose best of 3 or 5 sets. Normal sets default to 25 points; tap More for the other targets.',
        'Tap Continue to toss setup. New named teams are saved in Teams.',
      ],
    ),
    (
      icon: Icons.casino_outlined,
      title: 'Set up the toss',
      steps: [
        'Choose the toss winner, their serve/receive or court-side choice, who serves first and who starts on the left.',
        'Start the set when the choices are correct. Keep setting up returns to your choices; Discard setup leaves the opening toss without starting a match.',
        'Complete another toss before the deciding set. When editing an ongoing match, use Return to live match to keep its scores.',
      ],
    ),
    (
      icon: Icons.sports_volleyball_outlined,
      title: 'Score points and time-outs',
      steps: [
        'Tap +1 Point under the team that won the rally. Follow team names as court sides swap between sets and during the deciding set.',
        'Use the red Undo last point button to correct a mistake. Each team has up to two time-outs per set.',
        'When a set ends, review its result before starting the next set. Close the set-complete prompt if you need to correct the last point.',
      ],
    ),
    (
      icon: Icons.sync,
      title: 'Track player rotation',
      steps: [
        'After the opening toss, the live page asks Use rotation or Continue without rotation. Team names follow the toss court sides. When enabled, confirm all 12 jersey numbers before each set.',
        'Tap the floating Rotation court button to see positions and the server. Drag it to move; its position is remembered on this device. The receiving team rotates when it wins service. Changing ends does not rotate players.',
        'Use Substitute player for up to six regular substitutions per team per set. A starter leaves once and returns once, for the same substitute. Add multiple changes in one request; another request needs a completed rally.',
        'Correct number fixes typing mistakes only. Undo later lineup changes before undoing an earlier point. Libero replacements and exceptional substitutions are not tracked.',
      ],
    ),
    (
      icon: Icons.save_outlined,
      title: 'Save, finish or stop a match',
      steps: [
        'During live scoring, Save draft & leave stores the unfinished match on this device. Use the centre Resume button to return later.',
        'Keep match live lets you use other tabs. Tap the score banner or the centre volleyball button to return.',
        'Completed matches appear in Matches. To end early, use Stop match and enter a reason. Stopped matches are saved but excluded from rankings.',
      ],
    ),
    (
      icon: Icons.history,
      title: 'Find matches, teams and rankings',
      steps: [
        'Open Matches and tap a result to see its scorecard, sets, tosses and time-outs.',
        'Tap a team in Teams to view its dated match history. Search, filter and sort to find records.',
        'Rankings are calculated from completed results. Deleting a team asks for confirmation and also removes its related match history.',
      ],
    ),
    (
      icon: Icons.account_tree_outlined,
      title: 'Create a knockout tournament',
      steps: [
        'Open Tournaments and create a tournament with its name, venue and number of teams.',
        'Random draw uses named teams. A, B, C slots lets you create the draw first and assign names later. Each team can appear only once.',
        'Use Matches or Bracket tree to organize the draw. Add optional match dates, and drag or pinch to explore the tree. Byes advance teams automatically.',
        'Adding a team rebuilds the draw and clears its match dates after confirmation. Use the venue edit button to update the location.',
      ],
    ),
    (
      icon: Icons.backup_outlined,
      title: 'Back up and restore data',
      steps: [
        'In Settings, Download data saves a backup file. Save a live match as a draft first to include its latest progress.',
        'Upload data lets you Merge data or Replace all data. Merge adds missing records; existing tournament IDs keep their current draw and dates.',
        'Replace all data overwrites local records after confirmation. Keep an exported copy before replacing data, clearing browser storage or uninstalling the app.',
      ],
    ),
    (
      icon: Icons.install_mobile_outlined,
      title: 'Install and use offline',
      steps: [
        'On the website, tap Install near Settings. On Android, download the APK and open it to install.',
        'On iPhone, open the website in Safari, tap Share, then Add to Home Screen. If missing, use Edit Actions. Keep Open as Web App on if shown. Open the new Home Screen app online and check Settings says Ready offline before disconnecting.',
        'Use the internet for the initial download and full loading. Scoring and saved records work on the device afterward.',
        'The website and Android app store data separately. Use backup download and upload to move records between them.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => GradientBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBrandHeader(
        showSettings: false,
        onBack: () => Navigator.maybePop(context),
      ),
      bottomNavigationBar: const RouteGlassFooter(selectedIndex: -1),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'How to use',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'A quick guide to VolleyFlow. Tap a topic to see the steps.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 20),
                for (var i = 0; i < _sections.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: LiquidGlassPanel(
                      padding: EdgeInsets.zero,
                      child: Theme(
                        data: Theme.of(
                          context,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          key: PageStorageKey(_sections[i].title),
                          initiallyExpanded: i == 0,
                          iconColor: AppTheme.primary,
                          collapsedIconColor: AppTheme.textSecondary,
                          textColor: AppTheme.textPrimary,
                          collapsedTextColor: AppTheme.textPrimary,
                          leading: Icon(
                            _sections[i].icon,
                            color: AppTheme.primary,
                            size: 23,
                          ),
                          title: Text(
                            _sections[i].title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            8,
                          ),
                          children: [
                            for (var s = 0; s < _sections[i].steps.length; s++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      child: Text(
                                        '${s + 1}.',
                                        style: const TextStyle(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        _sections[i].steps[s],
                                        style: const TextStyle(
                                          color: AppTheme.textSecondary,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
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
