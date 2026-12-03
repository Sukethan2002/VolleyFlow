import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onSelectTab;

  const HomeScreen({super.key, required this.onSelectTab});

  void _showComingSoon(BuildContext context, String title) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$title will be added next.')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Volleyball scorecard',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Offline scoring, teams, match history, and tournaments.',
            style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 28),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 640 ? 3 : 2;

                return GridView.count(
                  crossAxisCount: columns,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: columns == 3 ? 1.22 : 1.08,
                  children: [
                    HomeActionCard(
                      title: 'New Match',
                      subtitle: 'Start scoring',
                      icon: Icons.sports_volleyball,
                      color: AppTheme.primary,
                      onTap: () => _showComingSoon(context, 'New Match'),
                    ),
                    HomeActionCard(
                      title: 'Teams',
                      subtitle: 'Add and manage',
                      icon: Icons.groups_outlined,
                      color: AppTheme.secondary,
                      onTap: () => onSelectTab(1),
                    ),
                    HomeActionCard(
                      title: 'Past Matches',
                      subtitle: 'View scorecards',
                      icon: Icons.history,
                      color: const Color(0xFFF39C6B),
                      onTap: () => onSelectTab(2),
                    ),
                    HomeActionCard(
                      title: 'Rankings',
                      subtitle: 'Team standings',
                      icon: Icons.leaderboard_outlined,
                      color: const Color(0xFF8E6BD8),
                      onTap: () => onSelectTab(3),
                    ),
                    HomeActionCard(
                      title: 'Tournaments',
                      subtitle: 'Draw and fixtures',
                      icon: Icons.emoji_events_outlined,
                      color: const Color(0xFFE0A800),
                      onTap: () => onSelectTab(4),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class HomeActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const HomeActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 34),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
