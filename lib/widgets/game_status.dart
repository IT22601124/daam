import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/difficulty.dart';
import '../models/piece.dart';
import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import 'game_piece.dart';

/// Displays a player or AI status banner with piece count, King count,
/// captured-piece count, and live turn / AI-thinking indicator.
class PlayerStatusCard extends StatelessWidget {
  const PlayerStatusCard({
    super.key,
    required this.side,
    required this.title,
    required this.subtitle,
    required this.remainingPieces,
    required this.kingCount,
    required this.capturedOpponentCount,
    required this.isActiveTurn,
    required this.palette,
    this.isThinking = false,
    this.difficulty,
  });

  final PlayerSide side;
  final String title;
  final String subtitle;
  final int remainingPieces;
  final int kingCount;
  final int capturedOpponentCount;
  final bool isActiveTurn;
  final BoardPalette palette;
  final bool isThinking;
  final AiDifficulty? difficulty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = context.watch<SettingsProvider>().strings;
    final activeBorderColor =
        side == PlayerSide.light ? AppColors.accentTeal : AppColors.primaryGold;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isActiveTurn
            ? (isDark
                ? AppColors.darkSurfaceElevated
                : AppColors.lightSurface)
            : theme.colorScheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActiveTurn
              ? activeBorderColor
              : theme.colorScheme.outline.withValues(alpha: 0.5),
          width: isActiveTurn ? 1.8 : 1.0,
        ),
        boxShadow: isActiveTurn
            ? [
                BoxShadow(
                  color: activeBorderColor.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          // Piece Avatar
          GamePieceWidget(
            piece: Piece(
              id: 'avatar_${side.name}',
              side: side,
              type: kingCount > 0 ? PieceType.king : PieceType.man,
            ),
            palette: palette,
            size: 38,
            isSelected: isActiveTurn,
          ),
          const SizedBox(width: 12),

          // Name & status text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (difficulty != null) ...[
                      const SizedBox(width: 6),
                      _DifficultyChip(
                        difficulty: difficulty!,
                        strings: strings,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (isThinking) ...[
                      SizedBox(
                        width: 11,
                        height: 11,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: activeBorderColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        isThinking ? strings.thinking : subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isActiveTurn
                              ? activeBorderColor
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.65),
                          fontWeight:
                              isActiveTurn ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Material & Captured counters
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StatPill(
                icon: Icons.circle,
                iconColor: side == PlayerSide.light
                    ? palette.lightPieceEdge
                    : palette.darkPieceInner,
                label: '$remainingPieces',
                tooltip: strings.piecesLeftTooltip,
              ),
              if (kingCount > 0) ...[
                const SizedBox(width: 6),
                _StatPill(
                  icon: Icons.workspace_premium_rounded,
                  iconColor: palette.crownGold,
                  label: '$kingCount',
                  tooltip: strings.kingsTooltip,
                ),
              ],
              const SizedBox(width: 6),
              _StatPill(
                icon: Icons.gps_fixed_rounded,
                iconColor: AppColors.accentCoral,
                label: '+$capturedOpponentCount',
                tooltip: strings.capturedPiecesTooltip,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.tooltip,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  const _DifficultyChip({
    required this.difficulty,
    required this.strings,
  });

  final AiDifficulty difficulty;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final color = switch (difficulty) {
      AiDifficulty.easy => AppColors.easyColor,
      AiDifficulty.medium => AppColors.mediumColor,
      AiDifficulty.hard => AppColors.hardColor,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        strings.difficultyTitle(difficulty),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Compact banner informing the player when Sri Lankan Daam mandatory capture
/// is active on their turn.
class MandatoryCaptureBanner extends StatelessWidget {
  const MandatoryCaptureBanner({
    super.key,
    required this.captureCount,
  });

  final int captureCount;

  @override
  Widget build(BuildContext context) {
    final strings = context.watch<SettingsProvider>().strings;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accentAmber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.accentAmber.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.bolt_rounded,
            size: 16,
            color: AppColors.accentAmber,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              strings.mandatoryCaptureBanner(captureCount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accentAmber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
