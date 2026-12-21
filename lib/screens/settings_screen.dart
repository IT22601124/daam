import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';

/// Settings screen for board theme, light/dark UI mode, audio, haptics,
/// move hints, coordinate labels, and clearing saved statistics.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final strings = settings.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.settings),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                // Section: Language
                _SectionHeader(title: strings.languageSection),
                const SizedBox(height: 10),
                _LanguageSelectorCard(
                  selectedLanguage: settings.language,
                  onSelect: settings.setLanguage,
                ),

                const SizedBox(height: 18),

                // Section: Board Theme
                _SectionHeader(title: strings.boardThemeSection),
                const SizedBox(height: 10),
                for (final boardTheme in BoardThemeType.values) ...[
                  _BoardThemeCard(
                    boardTheme: boardTheme,
                    isSelected: settings.boardTheme == boardTheme,
                    strings: strings,
                    onTap: () => settings.setBoardTheme(boardTheme),
                  ),
                  const SizedBox(height: 10),
                ],

                const SizedBox(height: 16),

                // Section: Appearance & Gameplay
                _SectionHeader(title: strings.appearanceAndGameplay),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(strings.darkAppTheme),
                        subtitle: Text(strings.darkAppThemeSub),
                        secondary: const Icon(Icons.dark_mode_rounded),
                        value: settings.darkMode,
                        onChanged: settings.setDarkMode,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: Text(strings.mandatoryCaptureTitle),
                        subtitle: Text(strings.mandatoryCaptureSub),
                        secondary: const Icon(Icons.bolt_rounded),
                        value: settings.mandatoryCapture,
                        onChanged: settings.setMandatoryCapture,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: Text(strings.moveHintsTitle),
                        subtitle: Text(strings.moveHintsSub),
                        secondary: const Icon(Icons.lightbulb_outline_rounded),
                        value: settings.showHints,
                        onChanged: settings.setShowHints,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: Text(strings.boardCoordsTitle),
                        subtitle: Text(strings.boardCoordsSub),
                        secondary: const Icon(Icons.grid_on_rounded),
                        value: settings.showCoordinates,
                        onChanged: settings.setShowCoordinates,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Section: Audio & Tactile
                _SectionHeader(title: strings.audioAndFeedback),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(strings.soundEffectsTitle),
                        subtitle: Text(strings.soundEffectsSub),
                        secondary: const Icon(Icons.volume_up_rounded),
                        value: settings.soundEnabled,
                        onChanged: settings.setSoundEnabled,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        title: Text(strings.hapticsTitle),
                        subtitle: Text(strings.hapticsSub),
                        secondary: const Icon(Icons.vibration_rounded),
                        value: settings.hapticsEnabled,
                        onChanged: settings.setHapticsEnabled,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Section: Data
                _SectionHeader(title: strings.savedScoresSection),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.accentCoral,
                    ),
                    title: Text(
                      strings.resetScoresTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.accentCoral,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(strings.resetScoresSub),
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
    final strings = settings.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.resetScoresDialogTitle),
        content: Text(strings.resetScoresDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentCoral,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.reset),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await settings.clearStats();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.scoresResetSnack)),
        );
      }
    }
  }
}

class _LanguageSelectorCard extends StatelessWidget {
  const _LanguageSelectorCard({
    required this.selectedLanguage,
    required this.onSelect,
  });

  final AppLanguage selectedLanguage;
  final ValueChanged<AppLanguage> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            for (int i = 0; i < AppLanguage.values.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _LanguageOptionTile(
                  language: AppLanguage.values[i],
                  isSelected: selectedLanguage == AppLanguage.values[i],
                  theme: theme,
                  onTap: () => onSelect(AppLanguage.values[i]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.language,
    required this.isSelected,
    required this.theme,
    required this.onTap,
  });

  final AppLanguage language;
  final bool isSelected;
  final ThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? theme.colorScheme.primary.withValues(alpha: 0.16)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline.withValues(alpha: 0.35),
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.language_rounded,
                size: 18,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  language.nativeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    required this.strings,
    required this.onTap,
  });

  final BoardThemeType boardTheme;
  final bool isSelected;
  final AppStrings strings;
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
                      strings.boardThemeName(boardTheme),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.boardThemeSubtitle(boardTheme),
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
