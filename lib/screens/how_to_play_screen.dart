import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';

/// Clear, player-friendly visual guide explaining the confirmed
/// Sri Lankan Daam (දාම්) rules implemented by the game engine.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  static const List<(IconData, Color)> _sectionMeta = [
    (Icons.grid_4x4_rounded, AppColors.primaryGold),
    (Icons.open_with_rounded, AppColors.accentTeal),
    (Icons.bolt_rounded, AppColors.accentAmber),
    (Icons.workspace_premium_rounded, AppColors.primaryGoldLight),
    (Icons.alt_route_rounded, AppColors.accentCoral),
    (Icons.emoji_events_rounded, AppColors.accentEmerald),
  ];

  @override
  Widget build(BuildContext context) {
    final strings = context.watch<SettingsProvider>().strings;
    final sections = strings.ruleSections;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.howToPlayTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                for (int i = 0; i < sections.length; i++) ...[
                  _RuleCard(
                    icon: _sectionMeta[i].$1,
                    accent: _sectionMeta[i].$2,
                    title: sections[i].$1,
                    body: sections[i].$2,
                  ),
                  if (i < sections.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      height: 1.5,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
