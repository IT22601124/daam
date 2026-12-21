import '../models/board.dart';
import '../models/game_state.dart';
import '../models/piece.dart';
import 'move_validator.dart';

/// Result of evaluating end-of-game win and draw conditions.
class GameOutcome {
  const GameOutcome({
    required this.status,
    required this.reason,
  });

  final GameStatus status;
  final GameEndReason reason;

  static const playing = GameOutcome(
    status: GameStatus.playing,
    reason: GameEndReason.none,
  );
}

/// Evaluates Sri Lankan Daam winning and drawing conditions after a move.
class WinnerDetector {
  const WinnerDetector({
    this.moveValidator = const MoveValidator(),
  });

  final MoveValidator moveValidator;

  /// Determines whether the match has ended after transitioning to [nextTurn].
  GameOutcome evaluate({
    required Board board,
    required PlayerSide nextTurn,
    required int kingOnlyPlies,
    required Map<String, int> positionCounts,
    required String currentPositionKey,
  }) {
    final rules = board.rules;

    // 1. All pieces captured check
    if (board.countPieces(nextTurn) == 0) {
      return GameOutcome(
        status: nextTurn == PlayerSide.dark
            ? GameStatus.lightWon
            : GameStatus.darkWon,
        reason: GameEndReason.allPiecesCaptured,
      );
    }

    // 2. Blocked / no legal moves check
    final nextLegalMoves = moveValidator.generateLegalMoves(board, nextTurn);
    if (nextLegalMoves.isEmpty) {
      return GameOutcome(
        status: nextTurn == PlayerSide.dark
            ? GameStatus.lightWon
            : GameStatus.darkWon,
        reason: GameEndReason.noLegalMoves,
      );
    }

    // 3. Threefold position repetition draw
    final occurrences = positionCounts[currentPositionKey] ?? 0;
    if (rules.repetitionDrawCount > 0 &&
        occurrences >= rules.repetitionDrawCount) {
      return const GameOutcome(
        status: GameStatus.draw,
        reason: GameEndReason.threefoldRepetition,
      );
    }

    // 4. King-only quiet move limit draw (40 plies without capture)
    if (rules.maxKingOnlyPlies > 0 && kingOnlyPlies >= rules.maxKingOnlyPlies) {
      return const GameOutcome(
        status: GameStatus.draw,
        reason: GameEndReason.kingOnlyMoveLimit,
      );
    }

    return GameOutcome.playing;
  }
}
