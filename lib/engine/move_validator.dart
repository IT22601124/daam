import '../models/board.dart';
import '../models/move.dart';
import '../models/piece.dart';
import 'capture_engine.dart';

/// Generates and validates all legal moves for a given board state and player.
///
/// Both the human UI and the AI search engine call [MoveValidator] so that
/// neither player can ever perform an illegal move.
class MoveValidator {
  const MoveValidator({
    this.captureEngine = const CaptureEngine(),
  });

  final CaptureEngine captureEngine;

  static const List<List<int>> _allDiagonals = [
    [-1, -1],
    [-1, 1],
    [1, -1],
    [1, 1],
  ];

  /// Returns the complete list of legal moves for [side] on [board].
  List<Move> generateLegalMoves(Board board, PlayerSide side) {
    final captures = captureEngine.generateCaptures(board, side);
    if (captures.isNotEmpty && board.rules.mandatoryCapture) {
      return captures;
    }

    final quietMoves = _generateQuietMoves(board, side);
    if (captures.isEmpty) {
      return quietMoves;
    }

    return [...captures, ...quietMoves];
  }

  /// Returns all legal moves starting from [origin] for [side].
  List<Move> legalMovesFrom(Board board, PlayerSide side, BoardPosition origin) {
    final all = generateLegalMoves(board, side);
    return all.where((m) => m.from == origin).toList(growable: false);
  }

  /// Returns true if [side] currently has at least one mandatory capture.
  bool hasMandatoryCapture(Board board, PlayerSide side) {
    if (!board.rules.mandatoryCapture) return false;
    return captureEngine.generateCaptures(board, side).isNotEmpty;
  }

  /// Strictly verifies that [move] is a legal move for [side] on [board].
  bool isLegalMove(Board board, PlayerSide side, Move move) {
    final legalMoves = generateLegalMoves(board, side);
    return legalMoves.contains(move);
  }

  List<Move> _generateQuietMoves(Board board, PlayerSide side) {
    final List<Move> moves = [];
    final rules = board.rules;
    final forwardDelta = rules.forwardRowDelta(side);
    final promotionRow = rules.promotionRowFor(side);

    for (final entry in board.piecesFor(side)) {
      final origin = entry.key;
      final piece = entry.value;

      if (piece.isMan) {
        final directions = rules.menMoveBackward
            ? _allDiagonals
            : [
                [forwardDelta, -1],
                [forwardDelta, 1],
              ];
        for (final dir in directions) {
          final nr = origin.row + dir[0];
          final nc = origin.col + dir[1];
          if (!board.isInside(nr, nc)) continue;
          if (board.pieceAt(nr, nc) != null) continue;

          final dest = BoardPosition(nr, nc);
          moves.add(
            Move(
              from: origin,
              to: dest,
              path: [origin, dest],
              promotesToKing: nr == promotionRow,
            ),
          );
        }
      } else if (rules.flyingKing) {
        // Flying King slides any number of unoccupied squares diagonally.
        for (final dir in _allDiagonals) {
          int nr = origin.row + dir[0];
          int nc = origin.col + dir[1];
          while (board.isInside(nr, nc) && board.pieceAt(nr, nc) == null) {
            final dest = BoardPosition(nr, nc);
            moves.add(
              Move(
                from: origin,
                to: dest,
                path: [origin, dest],
              ),
            );
            nr += dir[0];
            nc += dir[1];
          }
        }
      } else {
        // Single-step King variant (when flyingKing is disabled in config).
        for (final dir in _allDiagonals) {
          final nr = origin.row + dir[0];
          final nc = origin.col + dir[1];
          if (!board.isInside(nr, nc)) continue;
          if (board.pieceAt(nr, nc) != null) continue;
          final dest = BoardPosition(nr, nc);
          moves.add(
            Move(
              from: origin,
              to: dest,
              path: [origin, dest],
            ),
          );
        }
      }
    }

    return moves;
  }
}
