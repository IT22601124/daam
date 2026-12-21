import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/difficulty.dart';
import '../models/game_state.dart';
import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';

/// Polished Game Over modal displaying winner, match summary, captured piece
/// counts, and quick Play Again / Main Menu actions.
class GameOverDialog extends StatelessWidget {
  const GameOverDialog({
    super.key,
    required this.state,
    required this.difficulty,
    required this.onPlayAgain,
    required this.onBackToMenu,
  });

  final GameState state;
  final AiDifficulty difficulty;
  final VoidCallback onPlayAgain;
  final VoidCallback onBackToMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.watch<SettingsProvider>().strings;
    final isWin = state.status == GameStatus.lightWon;
    final isDraw = state.status == GameStatus.draw;

    final accentColor = isWin
        ? AppColors.accentEmerald
        : isDraw
            ? AppColors.primaryGold
            : AppColors.accentCoral;

    final headline = isWin
        ? strings.victory
        : isDraw
            ? strings.matchDrawn
            : strings.aiWins;

    final winnerLabel = isWin
        ? strings.winnerYou
        : isDraw
            ? strings.resultDraw
            : strings.winnerAi(difficulty);

    final iconData = isWin
        ? Icons.emoji_events_rounded
        : isDraw
            ? Icons.handshake_rounded
            : Icons.smart_toy_rounded;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.65),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.22),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Trophy / Outcome Badge
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor.withValues(alpha: 0.16),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: Icon(iconData, size: 38, color: accentColor),
            ),
            const SizedBox(height: 16),

            Text(
              headline,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              winnerLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              strings.endReasonDescription(state.endReason),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 20),

            // Match Summary Stats
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: _SummaryMetric(
                      label: strings.youCaptured,
                      value: '${state.lightCapturedCount}',
                      color: AppColors.accentTeal,
                    ),
                  ),
                  Expanded(
                    child: _SummaryMetric(
                      label: strings.aiCaptured,
                      value: '${state.darkCapturedCount}',
                      color: AppColors.accentCoral,
                    ),
                  ),
                  Expanded(
                    child: _SummaryMetric(
                      label: strings.totalMoves,
                      value: '${state.moveHistory.length}',
                      color: AppColors.primaryGold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Actions
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onPlayAgain,
                icon: const Icon(Icons.replay_rounded),
                label: Text(strings.playAgain),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onBackToMenu,
                icon: const Icon(Icons.home_rounded),
                label: Text(strings.backToMainMenu),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.reviewFinalBoard),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}
