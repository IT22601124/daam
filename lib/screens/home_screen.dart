import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/difficulty.dart';
import '../models/piece.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/game_constants.dart';
import '../widgets/game_piece.dart';
import 'best_scores_screen.dart';
import 'difficulty_screen.dart';
import 'game_screen.dart';
import 'how_to_play_screen.dart';
import 'online_lobby_screen.dart';
import 'settings_screen.dart';

/// Main Menu Screen for the Sri Lankan Daam offline mobile game.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final settings = context.watch<SettingsProvider>();
    final palette = settings.boardPalette;
    final strings = settings.strings;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF131B2A),
                    AppColors.darkBackground,
                    Color(0xFF0A0E16),
                  ]
                : const [
                    Color(0xFFFAF6EE),
                    AppColors.lightBackground,
                    Color(0xFFECE2CE),
                  ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 6),

                    // Brand Hero Logo: DAAM (දාම්)
                    _DaamHeroLogo(palette: palette, strings: strings),
                    const SizedBox(height: 22),

                    // Primary CTA: Play Against AI
                    _PrimaryPlayButton(
                      difficulty: settings.selectedDifficulty,
                      strings: strings,
                      onPressed: () {
                        context
                            .read<GameProvider>()
                            .startNewGame(settings.selectedDifficulty);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const GameScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // Secondary CTA: Online Multiplayer (2 Devices)
                    _MenuActionTile(
                      icon: Icons.public_rounded,
                      iconColor: AppColors.accentEmerald,
                      title: strings.onlineMultiplayer,
                      subtitle: strings.onlineMultiplayerSubtitle,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const OnlineLobbyScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),

                    // Difficulty Selection
                    _MenuActionTile(
                      icon: Icons.tune_rounded,
                      iconColor: AppColors.accentTeal,
                      title: strings.difficultySelection,
                      subtitle: strings.currentDifficultySubtitle(
                        settings.selectedDifficulty,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const DifficultyScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),

                    // Best Scores
                    _MenuActionTile(
                      icon: Icons.emoji_events_rounded,
                      iconColor: AppColors.primaryGold,
                      title: strings.bestScores,
                      subtitle: settings.totalGamesPlayed == 0
                          ? strings.bestScoresEmptySubtitle
                          : strings.bestScoresStatsSubtitle(
                              settings.totalWins,
                              settings.highestStreak,
                            ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const BestScoresScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),

                    // How to Play
                    _MenuActionTile(
                      icon: Icons.menu_book_rounded,
                      iconColor: AppColors.accentPurple,
                      title: strings.howToPlay,
                      subtitle: strings.howToPlaySubtitle,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const HowToPlayScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),

                    // Settings
                    _MenuActionTile(
                      icon: Icons.settings_rounded,
                      iconColor: AppColors.accentCoral,
                      title: strings.settings,
                      subtitle: strings.settingsSubtitle(settings.boardTheme),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 22),

                    // Offline badge footer
                    // Center(
                    //   child: Container(
                    //     padding: const EdgeInsets.symmetric(
                    //       horizontal: 14,
                    //       vertical: 7,
                    //     ),
                    //     decoration: BoxDecoration(
                    //       color: theme.colorScheme.onSurface
                    //           .withValues(alpha: 0.06),
                    //       borderRadius: BorderRadius.circular(20),
                    //     ),
                    //     child: Row(
                    //       mainAxisSize: MainAxisSize.min,
                    //       children: [
                    //         Icon(
                    //           Icons.offline_bolt_rounded,
                    //           size: 16,
                    //           color: AppColors.accentEmerald,
                    //         ),
                    //         const SizedBox(width: 6),
                    //         Flexible(
                    //           child: Text(
                    //             strings.offlineFooterBadge,
                    //             overflow: TextOverflow.ellipsis,
                    //             style: theme.textTheme.labelSmall?.copyWith(
                    //               fontWeight: FontWeight.w600,
                    //               color: theme.colorScheme.onSurface
                    //                   .withValues(alpha: 0.72),
                    //             ),
                    //           ),
                    //         ),
                    //       ],
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DaamHeroLogo extends StatelessWidget {
  const _DaamHeroLogo({required this.palette, required this.strings});

  final BoardPalette palette;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // Miniature stylized 2x2 board emblem with crowned Light & Dark pieces
        Container(
          width: 108,
          height: 108,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                palette.frameHighlight,
                palette.frameInner,
                palette.frameOuter,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryGold.withValues(alpha: 0.25),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          color: palette.lightSquare,
                          alignment: Alignment.center,
                          child: GamePieceWidget(
                            piece: const Piece(
                              id: 'logo_dark',
                              side: PlayerSide.dark,
                              type: PieceType.king,
                            ),
                            palette: palette,
                            size: 40,
                          ),
                        ),
                      ),
                      Expanded(child: Container(color: palette.darkSquare)),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: Container(color: palette.darkSquare)),
                      Expanded(
                        child: Container(
                          color: palette.lightSquare,
                          alignment: Alignment.center,
                          child: GamePieceWidget(
                            piece: const Piece(
                              id: 'logo_light',
                              side: PlayerSide.light,
                              type: PieceType.king,
                            ),
                            palette: palette,
                            size: 40,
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
        const SizedBox(height: 18),

        // Title: DAAM + Sinhala දාම්
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              GameConstants.appName,
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 5,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              GameConstants.sinhalaTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          strings.appSubtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _PrimaryPlayButton extends StatelessWidget {
  const _PrimaryPlayButton({
    required this.difficulty,
    required this.strings,
    required this.onPressed,
  });

  final AiDifficulty difficulty;
  final AppStrings strings;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryGoldLight,
            AppColors.primaryGold,
            AppColors.primaryGoldDark,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGold.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    size: 32,
                    color: Color(0xFF1E1302),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.playAgainstAi,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E1302),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        strings.quickMatchSubtitle(difficulty),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E1302).withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 18,
                  color: Color(0xFF1E1302),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuActionTile extends StatelessWidget {
  const _MenuActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
