/// Difficulty tiers for the offline AI opponent.
enum AiDifficulty {
  easy,
  medium,
  hard,
}

extension AiDifficultyX on AiDifficulty {
  String get id => name;

  String get title {
    switch (this) {
      case AiDifficulty.easy:
        return 'Easy';
      case AiDifficulty.medium:
        return 'Medium';
      case AiDifficulty.hard:
        return 'Hard';
    }
  }

  String get tagline {
    switch (this) {
      case AiDifficulty.easy:
        return 'Casual Village Play';
      case AiDifficulty.medium:
        return 'Tactical Challenger';
      case AiDifficulty.hard:
        return 'Grandmaster Daam';
    }
  }

  String get description {
    switch (this) {
      case AiDifficulty.easy:
        return 'Great for learning traditional Daam rules. Plays relaxed legal moves with basic capture awareness.';
      case AiDifficulty.medium:
        return 'Uses Minimax lookahead to spot multi-jumps, protect pieces, and push for Kings.';
      case AiDifficulty.hard:
        return 'Deep Alpha-Beta search with positional strategy, center control, and sharp endgame play.';
    }
  }

  /// Search ply depth used by Minimax / Alpha-Beta.
  int get searchDepth {
    switch (this) {
      case AiDifficulty.easy:
        return 1;
      case AiDifficulty.medium:
        return 3;
      case AiDifficulty.hard:
        return 5;
    }
  }

  static AiDifficulty fromId(String? id) {
    return AiDifficulty.values.firstWhere(
      (e) => e.id == id,
      orElse: () => AiDifficulty.medium,
    );
  }
}
