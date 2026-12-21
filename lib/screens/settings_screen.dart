import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';

/// Settings screen for board theme, light/dark UI mode, audio, haptics,
/// move hints, coordinate labels, and clearing saved statistics.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                // Section: Board Theme
                _SectionHeader(title: 'Board Theme'),
                const SizedBox(height: 10),
                for (final boardTheme in BoardThemeType.values) ...[
                  _BoardThemeCard(
                    boardTheme: boardTheme,
                    isSelected: settings.boardTheme == boardTheme,
                    onTap: () => settings.setBoardTheme(boardTheme),
                  ),
                  const SizedBox(height: 10),
                ],

                const SizedBox(height: 16),

                // Section: Appearance & Gameplay
                _SectionHeader(title: 'Appearance & Gameplay'),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Dark App Theme'),
                        subtitle: const Text('Switch between dark and light UI'),
                        secondary: const Icon(Icons.dark_mode_rounded),
                        value: settings.darkMode,
                        onChanged: settings.setDarkMode,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: const Text('Mandatory Capture (Daam Rule)'),
                        subtitle: const Text(
                          'Force jumping when a capture is available (applies on next new game)',
                        ),
                        secondary: const Icon(Icons.bolt_rounded),
                        value: settings.mandatoryCapture,
                        onChanged: settings.setMandatoryCapture,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: const Text('Mandatory Capture & Move Hints'),
                        subtitle: const Text(
                          'Highlight pieces with forced captures on your turn',
                        ),
                        secondary: const Icon(Icons.lightbulb_outline_rounded),
                        value: settings.showHints,
                        onChanged: settings.setShowHints,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: const Text('Board Coordinates'),
                        subtitle: const Text('Show A–L and 1–12 labels on frame'),
                        secondary: const Icon(Icons.grid_on_rounded),
                        value: settings.showCoordinates,
                        onChanged: settings.setShowCoordinates,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Section: Audio & Tactile
                _SectionHeader(title: 'Audio & Feedback'),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Sound Effects'),
                        subtitle: const Text(
                          'Wooden piece taps, capture knocks & victory chimes',
                        ),
                        secondary: const Icon(Icons.volume_up_rounded),
                        value: settings.soundEnabled,
                        onChanged: settings.setSoundEnabled,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: const Text('Haptic Feedback'),
                        subtitle: const Text('Subtle vibration on moves & captures'),
                        secondary: const Icon(Icons.vibration_rounded),
                        value: settings.hapticsEnabled,
                        onChanged: settings.setHapticsEnabled,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Section: Data
                _SectionHeader(title: 'Saved Scores'),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.accentCoral,
                    ),
                    title: Text(
                      'Reset Best Scores & Statistics',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.accentCoral,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text('Clear saved wins, streaks & records'),
                    onTap: () => _confirmResetStats(context, settings),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmResetStats(
    BuildContext context,
    SettingsProvider settings,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Scores?'),
        content: const Text(
          'This will permanently clear your wins, losses, streaks, and fastest victory records across all difficulties.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentCoral,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await settings.clearStats();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Best scores and statistics reset.')),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          letterSpacing: 1.2,
          fontWeight: FontWeight.w800,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _BoardThemeCard extends StatelessWidget {
  const _BoardThemeCard({
    required this.boardTheme,
    required this.isSelected,
    required this.onTap,
  });

  final BoardThemeType boardTheme;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.boardPalette(boardTheme);

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outline.withValues(alpha: 0.5),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Miniature 2x2 swatch
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: palette.frameInner,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: Container(color: palette.lightSquare)),
                            Expanded(child: Container(color: palette.darkSquare)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: Container(color: palette.darkSquare)),
                            Expanded(child: Container(color: palette.lightSquare)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      boardTheme.displayName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      boardTheme.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
