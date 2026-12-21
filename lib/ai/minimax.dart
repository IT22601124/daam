import 'dart:math' as math;

import '../engine/move_validator.dart';
import '../models/board.dart';
import '../models/move.dart';
import '../models/piece.dart';
import 'board_evaluator.dart';

/// Minimax and Alpha-Beta pruning search engine for Sri Lankan Daam.
///
/// Uses the exact same [MoveValidator] as human gameplay so every candidate and
/// selected move is guaranteed to obey all confirmed traditional Daam rules.
class MinimaxSearch {
  const MinimaxSearch({
    this.moveValidator = const MoveValidator(),
    this.evaluator = const BoardEvaluator(),
  });

  final MoveValidator moveValidator;
  final BoardEvaluator evaluator;

  static const int _infinity = 10000000;

  /// Medium difficulty search: Minimax to [maxDepth] with basic capture/king
  /// position evaluation and a safety time cap to keep gameplay snappy.
  Move? findBestMoveMinimax({
    required Board board,
    required PlayerSide aiSide,
    required int maxDepth,
    int timeLimitMs = 900,
    math.Random? random,
  }) {
    final legalMoves = moveValidator.generateLegalMoves(board, aiSide);
    if (legalMoves.isEmpty) return null;
    if (legalMoves.length == 1) return legalMoves.first;

    final stopwatch = Stopwatch()..start();
    final orderedMoves = _orderMoves(legalMoves, board.size);
    final rng = random ?? math.Random();

    Move bestMove = orderedMoves.first;
    int bestScore = -_infinity;
    final List<Move> tiedBest = [];

    for (final move in orderedMoves) {
      if (stopwatch.elapsedMilliseconds >= timeLimitMs) {
        break;
      }

      final nextBoard = board.applyMove(move);
      final score = _minimax(
        board: nextBoard,
        depth: maxDepth - 1,
        maximizing: false,
        aiSide: aiSide,
        currentTurn: aiSide.opponent,
        stopwatch: stopwatch,
        timeLimitMs: timeLimitMs,
      );

      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
        tiedBest
          ..clear()
          ..add(move);
      } else if (score == bestScore) {
        tiedBest.add(move);
      }
    }

    if (tiedBest.length > 1) {
      return tiedBest[rng.nextInt(tiedBest.length)];
    }
    return bestMove;
  }

  /// Hard difficulty search: Iterative deepening Minimax with Alpha-Beta
  /// pruning, tactical capture ordering, and strategic evaluation.
  Move? findBestMoveAlphaBeta({
    required Board board,
    required PlayerSide aiSide,
    required int maxDepth,
    int timeLimitMs = 1400,
    math.Random? random,
  }) {
    final legalMoves = moveValidator.generateLegalMoves(board, aiSide);
    if (legalMoves.isEmpty) return null;
    if (legalMoves.length == 1) return legalMoves.first;

    final stopwatch = Stopwatch()..start();
    final rng = random ?? math.Random();
    var orderedMoves = _orderMoves(legalMoves, board.size);

    Move bestMoveOverall = orderedMoves.first;

    // Iterative deepening: guarantees a strong best move even if deeper ply
    // hits the mobile responsiveness time limit.
    for (int depth = 2; depth <= maxDepth; depth++) {
      if (stopwatch.elapsedMilliseconds >= timeLimitMs) break;

      int alpha = -_infinity;
      const int beta = _infinity;
      int bestDepthScore = -_infinity;
      Move? bestDepthMove;
      final List<Move> tiedBest = [];
      bool completedDepth = true;

      for (final move in orderedMoves) {
        if (stopwatch.elapsedMilliseconds >= timeLimitMs) {
          completedDepth = false;
          break;
        }

        final nextBoard = board.applyMove(move);
        final score = _alphaBeta(
          board: nextBoard,
          depth: depth - 1,
          alpha: alpha,
          beta: beta,
          maximizing: false,
          aiSide: aiSide,
          currentTurn: aiSide.opponent,
          stopwatch: stopwatch,
          timeLimitMs: timeLimitMs,
        );

        if (score > bestDepthScore) {
          bestDepthScore = score;
          bestDepthMove = move;
          tiedBest
            ..clear()
            ..add(move);
        } else if (score == bestDepthScore) {
          tiedBest.add(move);
        }

        if (score > alpha) {
          alpha = score;
        }
      }

      if (bestDepthMove != null && (completedDepth || depth == 2)) {
        bestMoveOverall = tiedBest.length > 1
            ? tiedBest[rng.nextInt(tiedBest.length)]
            : bestDepthMove;

        // Place principal variation move first for better pruning at next depth
        orderedMoves = [
          bestMoveOverall,
          ...orderedMoves.where((m) => m != bestMoveOverall),
        ];
      }

      // Stop early if a forced win has been found
      if (bestDepthScore >= BoardEvaluator.winScore - 100) {
        break;
      }
    }

    return bestMoveOverall;
  }

  int _minimax({
    required Board board,
    required int depth,
    required bool maximizing,
    required PlayerSide aiSide,
    required PlayerSide currentTurn,
    required Stopwatch stopwatch,
    required int timeLimitMs,
  }) {
    final moves = moveValidator.generateLegalMoves(board, currentTurn);
    if (moves.isEmpty) {
      // Current player has no legal moves -> loses (prefer faster wins)
      return currentTurn == aiSide
          ? -(BoardEvaluator.winScore - (10 - depth))
          : (BoardEvaluator.winScore - (10 - depth));
    }

    if (depth <= 0 || stopwatch.elapsedMilliseconds >= timeLimitMs) {
      return evaluator.evaluate(board, aiSide, strategic: false);
    }

    if (maximizing) {
      int best = -_infinity;
      for (final move in moves) {
        if (stopwatch.elapsedMilliseconds >= timeLimitMs) break;
        final val = _minimax(
          board: board.applyMove(move),
          depth: depth - 1,
          maximizing: false,
          aiSide: aiSide,
          currentTurn: currentTurn.opponent,
          stopwatch: stopwatch,
          timeLimitMs: timeLimitMs,
        );
        if (val > best) best = val;
      }
      return best;
    } else {
      int best = _infinity;
      for (final move in moves) {
        if (stopwatch.elapsedMilliseconds >= timeLimitMs) break;
        final val = _minimax(
          board: board.applyMove(move),
          depth: depth - 1,
          maximizing: true,
          aiSide: aiSide,
          currentTurn: currentTurn.opponent,
          stopwatch: stopwatch,
          timeLimitMs: timeLimitMs,
        );
        if (val < best) best = val;
      }
      return best;
    }
  }

  int _alphaBeta({
    required Board board,
    required int depth,
    required int alpha,
    required int beta,
    required bool maximizing,
    required PlayerSide aiSide,
    required PlayerSide currentTurn,
    required Stopwatch stopwatch,
    required int timeLimitMs,
  }) {
    final moves = moveValidator.generateLegalMoves(board, currentTurn);
    if (moves.isEmpty) {
      return currentTurn == aiSide
          ? -(BoardEvaluator.winScore - (20 - depth))
          : (BoardEvaluator.winScore - (20 - depth));
    }

    // Tactical extension: avoid horizon blind spots when a forced capture is pending
    final bool hasForcedCapture = moves.first.isCapture;
    if (depth <= 0 && !hasForcedCapture) {
      return evaluator.evaluate(board, aiSide, strategic: true);
    }
    if (depth <= -2 || stopwatch.elapsedMilliseconds >= timeLimitMs) {
      return evaluator.evaluate(board, aiSide, strategic: true);
    }

    final orderedMoves = _orderMoves(moves, board.size);
    int a = alpha;
    int b = beta;

    if (maximizing) {
      int best = -_infinity;
      for (final move in orderedMoves) {
        final val = _alphaBeta(
          board: board.applyMove(move),
          depth: depth - 1,
          alpha: a,
          beta: b,
          maximizing: false,
          aiSide: aiSide,
          currentTurn: currentTurn.opponent,
          stopwatch: stopwatch,
          timeLimitMs: timeLimitMs,
        );
        if (val > best) best = val;
        if (best > a) a = best;
        if (b <= a) break; // Beta cutoff
      }
      return best;
    } else {
      int best = _infinity;
      for (final move in orderedMoves) {
        final val = _alphaBeta(
          board: board.applyMove(move),
          depth: depth - 1,
          alpha: a,
          beta: b,
          maximizing: true,
          aiSide: aiSide,
          currentTurn: currentTurn.opponent,
          stopwatch: stopwatch,
          timeLimitMs: timeLimitMs,
        );
        if (val < best) best = val;
        if (best < b) b = best;
        if (b <= a) break; // Alpha cutoff
      }
      return best;
    }
  }

  /// Orders candidate moves to maximize Alpha-Beta pruning efficiency:
  /// captures first (largest count first), promotions second, central squares third.
  List<Move> _orderMoves(List<Move> moves, int boardSize) {
    final center = (boardSize - 1) / 2.0;
    final copy = List<Move>.of(moves);
    copy.sort((a, b) {
      final scoreB = _movePriority(b, center);
      final scoreA = _movePriority(a, center);
      return scoreB.compareTo(scoreA);
    });
    return copy;
  }

  double _movePriority(Move move, double center) {
    double score = 0;
    if (move.isCapture) {
      score += 1000 + move.captureCount * 200;
    }
    if (move.promotesToKing) {
      score += 500;
    }
    final distFromCenter =
        (move.to.row - center).abs() + (move.to.col - center).abs();
    score += (center * 2 - distFromCenter) * 4;
    return score;
  }
}
