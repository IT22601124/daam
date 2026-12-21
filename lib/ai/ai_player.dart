import 'dart:math' as math;

import '../engine/move_validator.dart';
import '../models/board.dart';
import '../models/difficulty.dart';
import '../models/game_state.dart';
import '../models/move.dart';
import '../models/piece.dart';
import 'ai_runner_web.dart' if (dart.library.isolate) 'ai_runner_io.dart';
import 'minimax.dart';

/// Offline AI opponent supporting Easy, Medium, and Hard difficulty levels.
///
/// Uses [Isolate.run] for Medium and Hard search so heavy Minimax / Alpha-Beta
/// computation never drops frames on the Flutter UI thread.
class AiPlayer {
  const AiPlayer({
    this.moveValidator = const MoveValidator(),
    this.minimax = const MinimaxSearch(),
  });

  final MoveValidator moveValidator;
  final MinimaxSearch minimax;

  /// Asynchronously computes the next legal AI move without blocking the UI.
  Future<Move?> chooseMove({
    required GameState state,
    required AiDifficulty difficulty,
  }) async {
    if (state.isGameOver) return null;

    final board = state.board;
    final side = state.currentTurn;

    if (difficulty == AiDifficulty.easy) {
      return chooseMoveSync(board: board, aiSide: side, difficulty: difficulty);
    }

    // Run Minimax / Alpha-Beta off the main UI thread on native platforms,
    // and safely on Web where dart:isolate is unavailable.
    return runInBackground(() {
      return chooseMoveSync(
        board: board,
        aiSide: side,
        difficulty: difficulty,
      );
    });
  }

  /// Synchronous move computation (ideal for unit tests and isolate execution).
  Move? chooseMoveSync({
    required Board board,
    required PlayerSide aiSide,
    required AiDifficulty difficulty,
    math.Random? random,
  }) {
    final legalMoves = moveValidator.generateLegalMoves(board, aiSide);
    if (legalMoves.isEmpty) return null;
    if (legalMoves.length == 1) return legalMoves.first;

    final rng = random ?? math.Random();
    Move? selected;

    switch (difficulty) {
      case AiDifficulty.easy:
        selected = _chooseEasyMove(legalMoves, rng);
        break;
      case AiDifficulty.medium:
        selected = minimax.findBestMoveMinimax(
          board: board,
          aiSide: aiSide,
          maxDepth: difficulty.searchDepth,
          random: rng,
        );
        break;
      case AiDifficulty.hard:
        selected = minimax.findBestMoveAlphaBeta(
          board: board,
          aiSide: aiSide,
          maxDepth: difficulty.searchDepth,
          random: rng,
        );
        break;
    }

    // Final safety guarantee: AI must NEVER return an illegal move.
    if (selected == null || !legalMoves.contains(selected)) {
      return legalMoves.first;
    }
    return selected;
  }

  /// Easy AI: random legal move selection with simple capture/promotion preference.
  Move _chooseEasyMove(List<Move> legalMoves, math.Random rng) {
    final captures = legalMoves.where((m) => m.isCapture).toList();
    if (captures.isNotEmpty) {
      captures.sort((a, b) => b.captureCount.compareTo(a.captureCount));
      final topCount = captures.first.captureCount;
      final bestCaptures =
          captures.where((m) => m.captureCount == topCount).toList();
      return bestCaptures[rng.nextInt(bestCaptures.length)];
    }

    final promotions = legalMoves.where((m) => m.promotesToKing).toList();
    if (promotions.isNotEmpty && rng.nextDouble() < 0.7) {
      return promotions[rng.nextInt(promotions.length)];
    }

    return legalMoves[rng.nextInt(legalMoves.length)];
  }
}
