import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';
import 'home_screen.dart';

/// Interactive first-launch guidelines walkthrough introducing traditional
/// Sri Lankan Daam (දාම්) rules before entering [HomeScreen].
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_GuideSlide> _slides = [
    _GuideSlide(
      icon: Icons.grid_4x4_rounded,
      accent: AppColors.primaryGold,
      badge: 'STEP 1 OF 4',
      title: '12×12 Board & White Spaces',
      description:
          'Traditional Sri Lankan Daam is played on a 12×12 checkered board.\n\n'
          'Each player starts with 30 pieces placed on the white spaces across their first 5 ranks. You play from the bottom and move first.',
      tip: 'Tap any of your pieces to highlight legal diagonal moves.',
    ),
    _GuideSlide(
      icon: Icons.bolt_rounded,
      accent: AppColors.accentTeal,
      badge: 'STEP 2 OF 4',
      title: 'Forward Moves & Multi-Hops',
      description:
          'Regular pieces move one white space diagonally forward onto an empty square.\n\n'
          'Capture opponent pieces by hopping diagonally over them into an open space beyond. Multiple hops in a single turn are allowed whenever available.',
      tip: 'Orange rings mark capture landing spots and jump paths.',
    ),
    _GuideSlide(
      icon: Icons.workspace_premium_rounded,
      accent: AppColors.accentAmber,
      badge: 'STEP 3 OF 4',
      title: 'Flying Kings & Edge Rebound',
      description:
          'Reach the opposite edge of the board to crown a King (Dama). Kings glide any number of empty squares diagonally.\n\n'
          'King multi-captures continue along the same diagonal — except when a capture reaches a board edge, where it can rebound along the next diagonal!',
      tip: 'Capture all opponent pieces to win the match.',
    ),
    _GuideSlide(
      icon: Icons.smart_toy_rounded,
      accent: AppColors.accentPurple,
      badge: 'STEP 4 OF 4',
      title: 'Offline AI & Custom Themes',
      description:
          'Challenge Easy, Medium (Minimax), or Hard (Alpha-Beta) AI anytime with zero internet required.\n\n'
          'Switch between 3 premium board themes, toggle sound or Mandatory Capture rules in Settings, and track your Best Scores.',
      tip: 'You can revisit these rules anytime from "How to Play".',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    await context.read<SettingsProvider>().markGuidelinesSeen();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                // Top bar: Guidelines label + Skip button
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                  child: Row(
                    children: [
                      Text(
                        'GAME GUIDELINES',
                        style: theme.textTheme.labelMedium?.copyWith(
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _completeOnboarding,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),

                // Swipeable slides
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      return _GuideSlideCard(slide: _slides[index]);
                    },
                  ),
                ),

                // Page dots & action button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (index) {
                          final active = index == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 26 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _nextPage,
                          icon: Icon(
                            isLastPage
                                ? Icons.play_arrow_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(isLastPage ? 'Start Playing' : 'Next'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideSlide {
  const _GuideSlide({
    required this.icon,
    required this.accent,
    required this.badge,
    required this.title,
    required this.description,
    required this.tip,
  });

  final IconData icon;
  final Color accent;
  final String badge;
  final String title;
  final String description;
  final String tip;
}

class _GuideSlideCard extends StatelessWidget {
  const _GuideSlideCard({required this.slide});

  final _GuideSlide slide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          const SizedBox(height: 12),

          // Highlight Emblem Circle
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: slide.accent.withValues(alpha: 0.14),
              border: Border.all(
                color: slide.accent.withValues(alpha: 0.45),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: slide.accent.withValues(alpha: 0.2),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(slide.icon, size: 54, color: slide.accent),
          ),

          const SizedBox(height: 24),

          // Step Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: slide.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              slide.badge,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: slide.accent,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Title
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 14),

          // Rule description
          Text(
            slide.description,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.55,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),

          const SizedBox(height: 20),

          // Quick Tip Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tips_and_updates_rounded,
                  size: 18,
                  color: slide.accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    slide.tip,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
