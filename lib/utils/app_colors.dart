import 'package:flutter/material.dart';

/// Supported visual themes for the Daam board.
enum BoardThemeType {
  royalTeak,
  midnightEmerald,
  ceylonSapphire,
}

extension BoardThemeTypeX on BoardThemeType {
  String get id => name;

  String get displayName {
    switch (this) {
      case BoardThemeType.royalTeak:
        return 'Royal Teak';
      case BoardThemeType.midnightEmerald:
        return 'Midnight Emerald';
      case BoardThemeType.ceylonSapphire:
        return 'Ceylon Sapphire';
    }
  }

  String get subtitle {
    switch (this) {
      case BoardThemeType.royalTeak:
        return 'Warm traditional Sri Lankan wood';
      case BoardThemeType.midnightEmerald:
        return 'Dark emerald & obsidian finish';
      case BoardThemeType.ceylonSapphire:
        return 'Modern royal sapphire & marble';
    }
  }

  bool get isDarkBoard => this == BoardThemeType.midnightEmerald;

  static BoardThemeType fromId(String? id) {
    return BoardThemeType.values.firstWhere(
      (e) => e.id == id,
      orElse: () => BoardThemeType.royalTeak,
    );
  }
}

/// Color palette for a specific Daam board theme.
class BoardPalette {
  const BoardPalette({
    required this.frameOuter,
    required this.frameInner,
    required this.frameHighlight,
    required this.lightSquare,
    required this.darkSquare,
    required this.darkSquareGrain,
    required this.coordinateText,
    required this.selectedGlow,
    required this.validMoveDot,
    required this.captureTarget,
    required this.lastMoveTint,
    required this.forcedPieceRing,
    required this.lightPieceBase,
    required this.lightPieceEdge,
    required this.lightPieceInner,
    required this.darkPieceBase,
    required this.darkPieceEdge,
    required this.darkPieceInner,
    required this.crownGold,
    required this.crownShadow,
  });

  final Color frameOuter;
  final Color frameInner;
  final Color frameHighlight;
  final Color lightSquare;
  final Color darkSquare;
  final Color darkSquareGrain;
  final Color coordinateText;
  final Color selectedGlow;
  final Color validMoveDot;
  final Color captureTarget;
  final Color lastMoveTint;
  final Color forcedPieceRing;
  final Color lightPieceBase;
  final Color lightPieceEdge;
  final Color lightPieceInner;
  final Color darkPieceBase;
  final Color darkPieceEdge;
  final Color darkPieceInner;
  final Color crownGold;
  final Color crownShadow;
}

/// Centralized application color tokens and board palettes.
class AppColors {
  AppColors._();

  // Brand colors — warm gold + deep Ceylon royal slate
  static const Color primaryGold = Color(0xFFE5A93C);
  static const Color primaryGoldLight = Color(0xFFFFD166);
  static const Color primaryGoldDark = Color(0xFFB57A19);
  static const Color accentTeal = Color(0xFF14B8A6);
  static const Color accentCoral = Color(0xFFEF5350);
  static const Color accentEmerald = Color(0xFF10B981);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentPurple = Color(0xFF8B5CF6);

  // Dark UI surfaces
  static const Color darkBackground = Color(0xFF0F141E);
  static const Color darkSurface = Color(0xFF18202F);
  static const Color darkSurfaceElevated = Color(0xFF222D42);
  static const Color darkBorder = Color(0xFF2E3B52);

  // Light UI surfaces
  static const Color lightBackground = Color(0xFFF6F2EA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEDE6D8);
  static const Color lightBorder = Color(0xFFDCD2BE);

  // Difficulty accents
  static const Color easyColor = Color(0xFF10B981);
  static const Color mediumColor = Color(0xFFF59E0B);
  static const Color hardColor = Color(0xFFEF4444);

  static BoardPalette boardPalette(BoardThemeType theme) {
    switch (theme) {
      case BoardThemeType.royalTeak:
        return const BoardPalette(
          frameOuter: Color(0xFF3E2212),
          frameInner: Color(0xFF5D341C),
          frameHighlight: Color(0xFF8C532E),
          lightSquare: Color(0xFFFAF3E6),
          darkSquare: Color(0xFF6E3F24),
          darkSquareGrain: Color(0xFF5C331C),
          coordinateText: Color(0xFFEBD3AE),
          selectedGlow: Color(0xFF0D9488),
          validMoveDot: Color(0xFF0D9488),
          captureTarget: Color(0xFFEA580C),
          lastMoveTint: Color(0x55F59E0B),
          forcedPieceRing: Color(0xFFEA580C),
          // High-contrast Ceylon Crimson vs Obsidian Black on white playable squares
          lightPieceBase: Color(0xFFC62828),
          lightPieceEdge: Color(0xFF7F1111),
          lightPieceInner: Color(0xFFE53935),
          darkPieceBase: Color(0xFF262220),
          darkPieceEdge: Color(0xFF0B0A09),
          darkPieceInner: Color(0xFF423B38),
          crownGold: Color(0xFFFFD54F),
          crownShadow: Color(0xFF8C5A00),
        );

      case BoardThemeType.midnightEmerald:
        return const BoardPalette(
          frameOuter: Color(0xFF0D161C),
          frameInner: Color(0xFF1A2A33),
          frameHighlight: Color(0xFF2E4957),
          lightSquare: Color(0xFFE8F1ED),
          darkSquare: Color(0xFF1B4942),
          darkSquareGrain: Color(0xFF143A34),
          coordinateText: Color(0xFF9AC2B8),
          selectedGlow: Color(0xFF0284C7),
          validMoveDot: Color(0xFF059669),
          captureTarget: Color(0xFFE11D48),
          lastMoveTint: Color(0x550EA5E9),
          forcedPieceRing: Color(0xFFE11D48),
          // Vibrant Royal Amber vs Midnight Slate on pearl-white playable squares
          lightPieceBase: Color(0xFFD97706),
          lightPieceEdge: Color(0xFF78350F),
          lightPieceInner: Color(0xFFF59E0B),
          darkPieceBase: Color(0xFF1E293B),
          darkPieceEdge: Color(0xFF090E17),
          darkPieceInner: Color(0xFF334155),
          crownGold: Color(0xFFFFF176),
          crownShadow: Color(0xFF78350F),
        );

      case BoardThemeType.ceylonSapphire:
        return const BoardPalette(
          frameOuter: Color(0xFF14213D),
          frameInner: Color(0xFF21355E),
          frameHighlight: Color(0xFF3B5998),
          lightSquare: Color(0xFFF4F7FB),
          darkSquare: Color(0xFF274472),
          darkSquareGrain: Color(0xFF1E365C),
          coordinateText: Color(0xFFBDD0EE),
          selectedGlow: Color(0xFFD97706),
          validMoveDot: Color(0xFF0284C7),
          captureTarget: Color(0xFFE11D48),
          lastMoveTint: Color(0x55F59E0B),
          forcedPieceRing: Color(0xFFE11D48),
          // Ceylon Ruby vs Deep Navy Obsidian on crisp white playable squares
          lightPieceBase: Color(0xFFBE123C),
          lightPieceEdge: Color(0xFF700A24),
          lightPieceInner: Color(0xFFE11D48),
          darkPieceBase: Color(0xFF172554),
          darkPieceEdge: Color(0xFF090F26),
          darkPieceInner: Color(0xFF1E3A8A),
          crownGold: Color(0xFFFFD700),
          crownShadow: Color(0xFF7A4D00),
        );
    }
  }
}
