import '../engine/move_validator.dart';
import '../models/board.dart';
import '../models/piece.dart';

/// Heuristic evaluation function for Sri Lankan Daam board positions.
///
/// Positive scores favor [perspective]; negative scores favor the opponent.
class BoardEvaluator {
  const BoardEvaluator({
    this.moveValidator = const MoveValidator(),
  });

  final MoveValidator moveValidator;

  static const int manValue = 100;
  static const int kingValue = 360;
  static const int winScore = 100000;

  /// Evaluates [board] from [perspective]'s point of view.
  ///
  /// When [strategic] is true (Hard mode), adds deeper positional heuristics
  /// including long-diagonal king dominance, home-rank defense, and mobility.
  int evaluate(
    Board board,
    PlayerSide perspective, {
    bool strategic = true,
  }) {
    final size = board.size;
    final opponent = perspective.opponent;

    int myPieces = 0;
    int oppPieces = 0;
    int score = 0;

    final int myHomeRow = perspective == PlayerSide.light ? size - 1 : 0;
    final int oppHomeRow = opponent == PlayerSide.light ? size - 1 : 0;

    for (final entry in board.allPieces) {
      final pos = entry.key;
      final piece = entry.value;
      final isMine = piece.side == perspective;

      if (isMine) {
        myPieces++;
      } else {
        oppPieces++;
      }

      int pieceScore = piece.isKing ? kingValue : manValue;

      if (piece.isMan) {
        // Advancement toward opponent's promotion rank
        final advancement = piece.side == PlayerSide.light
            ? (size - 1 - pos.row)
            : pos.row;
        pieceScore += advancement * (strategic ? 4 : 3);

        if (strategic) {
          // Safe outer column bonus (cannot be jumped on board edge)
          if (pos.col == 0 || pos.col == size - 1) {
            pieceScore += 6;
          }

          // Home back-rank guard bonus to resist opponent promotions
          final homeRow = isMine ? myHomeRow : oppHomeRow;
          if (pos.row == homeRow) {
            pieceScore += 12;
          }
        }
      } else {
        // Flying King positional bonuses
        if (strategic) {
          // Long diagonal dominance (top-left to bottom-right on white spaces,
          // or bottom-left to top-right on dark spaces)
          final onLongDiagonal = board.rules.playOnLightSquares
              ? (pos.row == pos.col)
              : (pos.row + pos.col == size - 1);
          if (onLongDiagonal) {
            pieceScore += 22;
          }
        }
      }

      // Center control bonus (especially strong on a 12x12 board)
      final centerMin = size ~/ 4;
      final centerMax = size - 1 - centerMin;
      if (pos.row >= centerMin &&
          pos.row <= centerMax &&
          pos.col >= centerMin &&
          pos.col <= centerMax) {
        pieceScore += piece.isKing ? 18 : 10;
      }

      score += isMine ? pieceScore : -pieceScore;
    }

    if (myPieces == 0) return -winScore;
    if (oppPieces == 0) return winScore;

    // Endgame bonus for active mobility & trade advantage when ahead in material
    if (strategic && (myPieces + oppPieces) <= 18) {
      final myMoves = moveValidator.generateLegalMoves(board, perspective);
      final oppMoves = moveValidator.generateLegalMoves(board, opponent);
      if (myMoves.isEmpty) return -winScore;
      if (oppMoves.isEmpty) return winScore;
      score += (myMoves.length - oppMoves.length) * 4;
    }

    return score;
  }
}
