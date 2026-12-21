import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/difficulty.dart';
import '../providers/settings_provider.dart';
import '../services/storage_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';

/// Displays offline Best Scores, win streaks, and per-difficulty statistics.
class BestScoresScreen extends StatelessWidget {
  const BestScoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final strings = settings.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.bestScores),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                // Overall Hero Banner
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primaryGold.withValues(alpha: 0.22),
                        AppColors.accentTeal.withValues(alpha: 0.14),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.primaryGold.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _OverallMetric(
                          label: strings.games,
                          value: '${settings.totalGamesPlayed}',
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Expanded(
                        child: _OverallMetric(
                          label: strings.totalWins,
                          value: '${settings.totalWins}',
                          color: AppColors.accentEmerald,
                        ),
                      ),
                      Expanded(
                        child: _OverallMetric(
                          label: strings.bestStreak,
                          value: '${settings.highestStreak}',
                          color: AppColors.primaryGold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                for (final difficulty in AiDifficulty.values) ...[
                  _DifficultyScoreCard(
                    difficulty: difficulty,
                    stats: settings.statsFor(difficulty),
                    strings: strings,
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OverallMetric extends StatelessWidget {
  const _OverallMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }
}

class _DifficultyScoreCard extends StatelessWidget {
  const _DifficultyScoreCard({
    required this.difficulty,
    required this.stats,
    required this.strings,
  });

  final AiDifficulty difficulty;
  final DifficultyStats stats;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = switch (difficulty) {
      AiDifficulty.easy => AppColors.easyColor,
      AiDifficulty.medium => AppColors.mediumColor,
      AiDifficulty.hard => AppColors.hardColor,
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 24,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.aiTierLabel(difficulty),
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    strings.winRateBadge(stats.winRate),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _MiniStat(label: strings.wins, value: '${stats.wins}')),
                Expanded(child: _MiniStat(label: strings.losses, value: '${stats.losses}')),
                Expanded(child: _MiniStat(label: strings.draws, value: '${stats.draws}')),
                Expanded(child: _MiniStat(label: strings.streak, value: '${stats.bestStreak}')),
              ],
            ),
            const Divider(height: 24),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                Text(
                  strings.fastestWin(stats.fewestMovesToWin),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
                Text(
                  strings.bestCaptures(stats.mostCapturesInGame),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}
