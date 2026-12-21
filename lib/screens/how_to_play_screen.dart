import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Clear, player-friendly visual guide explaining the confirmed
/// Sri Lankan Daam (දාම්) rules implemented by the game engine.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('How to Play Daam'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: const [
                _RuleCard(
                  icon: Icons.grid_4x4_rounded,
                  accent: AppColors.primaryGold,
                  title: '1. Board & Setup (12×12)',
                  body:
                      'Played on a 12×12 checkered board with 30 pieces per player placed on the white spaces in the first five ranks on each player\'s side. '
                      'You move first from the bottom side of the board.',
                ),
                SizedBox(height: 12),
                _RuleCard(
                  icon: Icons.open_with_rounded,
                  accent: AppColors.accentTeal,
                  title: '2. Regular Piece Movement',
                  body:
                      'Regular pieces move one white square diagonally forward onto an adjacent empty space. '
                      'Regular pieces cannot move backward (only crowned Kings can move in all four diagonal directions).',
                ),
                SizedBox(height: 12),
                _RuleCard(
                  icon: Icons.bolt_rounded,
                  accent: AppColors.accentAmber,
                  title: '3. Capturing & Multiple Hops',
                  body:
                      'Opponent pieces are captured by hopping diagonally over them into the empty white space beyond. '
                      'Multiple hops by one piece are allowed in a single turn whenever further jumps are possible. '
                      '(Optional: you can enable Mandatory Capture in Settings for forced-jump variants.)',
                ),
                SizedBox(height: 12),
                _RuleCard(
                  icon: Icons.workspace_premium_rounded,
                  accent: AppColors.primaryGoldLight,
                  title: '4. Crowning a King (Dama)',
                  body:
                      'When a regular piece reaches the opposite edge of the board from where it started, it becomes a King (Dama).\n\n'
                      'Kings may move diagonally any number of open spaces in any direction. '
                      'They may not hop over friendly pieces, nor hop over opponent pieces except to capture them.',
                ),
                SizedBox(height: 12),
                _RuleCard(
                  icon: Icons.alt_route_rounded,
                  accent: AppColors.accentCoral,
                  title: '5. King Captures & Edge Rebound',
                  body:
                      'A King captures proceeding along its diagonal in one direction as long as the space beyond the opponent piece is empty.\n\n'
                      'Multiple captures for a King can only be made along the SAME diagonal — EXCEPT when a capture brings the King to an edge of the board, '
                      'where it may continue capturing along the next available diagonal if possible.',
                ),
                SizedBox(height: 12),
                _RuleCard(
                  icon: Icons.emoji_events_rounded,
                  accent: AppColors.accentEmerald,
                  title: '6. Winning the Game',
                  body:
                      'The player who captures all of the opponent\'s pieces (or leaves the opponent with no legal moves) wins!',
                ),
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
