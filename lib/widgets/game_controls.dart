import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';

/// Bottom action bar on the Game Screen: Undo, Restart, Sound Toggle, and Exit.
class GameControlsBar extends StatelessWidget {
  const GameControlsBar({
    super.key,
    required this.canUndo,
    required this.soundEnabled,
    required this.onUndo,
    required this.onRestart,
    required this.onToggleSound,
    required this.onExit,
  });

  final bool canUndo;
  final bool soundEnabled;
  final VoidCallback onUndo;
  final VoidCallback onRestart;
  final VoidCallback onToggleSound;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.watch<SettingsProvider>().strings;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ControlButton(
            icon: Icons.undo_rounded,
            label: strings.undo,
            enabled: canUndo,
            onTap: onUndo,
          ),
          _ControlButton(
            icon: Icons.refresh_rounded,
            label: strings.restart,
            onTap: onRestart,
          ),
          _ControlButton(
            icon: soundEnabled
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            label: soundEnabled ? strings.soundOn : strings.muted,
            isHighlighted: soundEnabled,
            onTap: onToggleSound,
          ),
          _ControlButton(
            icon: Icons.home_rounded,
            label: strings.menu,
            onTap: onExit,
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.isHighlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = !enabled
        ? theme.colorScheme.onSurface.withValues(alpha: 0.3)
        : isHighlighted
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface;

    return Expanded(
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
