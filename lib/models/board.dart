import 'game_rules.dart';
import 'move.dart';
import 'piece.dart';

/// Immutable snapshot of all squares and pieces on the Daam board.
///
/// Backed by a flat [List<Piece?>] of length `size * size` for fast indexed
/// lookups and efficient cloning during AI search.
class Board {
  Board._(this.rules, this._cells);

  /// Creates an empty board using [rules].
  factory Board.empty({
    GameRulesConfig rules = const GameRulesConfig.classicSriLankan(),
  }) {
    return Board._(
      rules,
      List<Piece?>.filled(rules.boardSize * rules.boardSize, null),
    );
  }

  /// Creates the standard starting board layout for [rules].
  ///
  /// For 12x12 Sri Lankan Daam (white spaces):
  /// - Dark (AI) occupies the 30 white spaces on rows 0..4.
  /// - Light (Human) occupies the 30 white spaces on rows 7..11.
  /// - Rows 5..6 remain empty.
  factory Board.initial({
    GameRulesConfig rules = const GameRulesConfig.classicSriLankan(),
  }) {
    final size = rules.boardSize;
    final cells = List<Piece?>.filled(size * size, null);

    int darkIndex = 1;
    for (int r = 0; r < rules.startingRowsPerPlayer; r++) {
      for (int c = 0; c < size; c++) {
        if (rules.isPlayableSquare(r, c)) {
          cells[r * size + c] = Piece(
            id: 'D_$darkIndex',
            side: PlayerSide.dark,
          );
          darkIndex++;
        }
      }
    }

    int lightIndex = 1;
    for (int r = size - rules.startingRowsPerPlayer; r < size; r++) {
      for (int c = 0; c < size; c++) {
        if (rules.isPlayableSquare(r, c)) {
          cells[r * size + c] = Piece(
            id: 'L_$lightIndex',
            side: PlayerSide.light,
          );
          lightIndex++;
        }
      }
    }

    return Board._(rules, cells);
  }

  /// Creates a board populated from an explicit map of positions to pieces.
  /// Useful for tests, puzzles, and future online state hydration.
  factory Board.fromMap(
    Map<BoardPosition, Piece> placements, {
    GameRulesConfig rules = const GameRulesConfig.classicSriLankan(),
  }) {
    final size = rules.boardSize;
    final cells = List<Piece?>.filled(size * size, null);
    for (final entry in placements.entries) {
      final pos = entry.key;
      if (pos.row >= 0 && pos.row < size && pos.col >= 0 && pos.col < size) {
        cells[pos.row * size + pos.col] = entry.value;
      }
    }
    return Board._(rules, cells);
  }

  final GameRulesConfig rules;
  final List<Piece?> _cells;

  int get size => rules.boardSize;

  bool isInside(int row, int col) =>
      row >= 0 && row < size && col >= 0 && col < size;

  bool isDarkSquare(int row, int col) => rules.isDarkSquare(row, col);

  bool isPlayableSquare(int row, int col) => rules.isPlayableSquare(row, col);

  Piece? pieceAt(int row, int col) {
    if (!isInside(row, col)) return null;
    return _cells[row * size + col];
  }

  Piece? pieceAtPos(BoardPosition pos) => pieceAt(pos.row, pos.col);

  /// Returns a copy of this board with a single square updated.
  Board copyWithPiece(BoardPosition pos, Piece? piece) {
    final next = List<Piece?>.of(_cells, growable: false);
    next[pos.row * size + pos.col] = piece;
    return Board._(rules, next);
  }

  /// Applies a validated [move] and returns the resulting board.
  ///
  /// Handles moving the piece from `move.from` to `move.to`, removing all
  /// `move.capturedPositions`, and promoting the piece if `move.promotesToKing`.
  Board applyMove(Move move) {
    final movingPiece = pieceAtPos(move.from);
    if (movingPiece == null) {
      throw StateError('No piece at move origin ${move.from}');
    }

    final next = List<Piece?>.of(_cells, growable: false);
    next[move.from.row * size + move.from.col] = null;

    for (final captured in move.capturedPositions) {
      next[captured.row * size + captured.col] = null;
    }

    final finalPiece =
        move.promotesToKing ? movingPiece.promote() : movingPiece;
    next[move.to.row * size + move.to.col] = finalPiece;

    return Board._(rules, next);
  }

  /// Iterates over all occupied positions for [side].
  Iterable<MapEntry<BoardPosition, Piece>> piecesFor(PlayerSide side) sync* {
    for (int r = 0; r < size; r++) {
      final rowOffset = r * size;
      for (int c = 0; c < size; c++) {
        final piece = _cells[rowOffset + c];
        if (piece != null && piece.side == side) {
          yield MapEntry(BoardPosition(r, c), piece);
        }
      }
    }
  }

  /// Iterates over all pieces currently on the board.
  Iterable<MapEntry<BoardPosition, Piece>> get allPieces sync* {
    for (int r = 0; r < size; r++) {
      final rowOffset = r * size;
      for (int c = 0; c < size; c++) {
        final piece = _cells[rowOffset + c];
        if (piece != null) {
          yield MapEntry(BoardPosition(r, c), piece);
        }
      }
    }
  }

  int countPieces(PlayerSide side) {
    int count = 0;
    for (final piece in _cells) {
      if (piece != null && piece.side == side) count++;
    }
    return count;
  }

  int countKings(PlayerSide side) {
    int count = 0;
    for (final piece in _cells) {
      if (piece != null && piece.side == side && piece.isKing) count++;
    }
    return count;
  }

  int countMen(PlayerSide side) {
    int count = 0;
    for (final piece in _cells) {
      if (piece != null && piece.side == side && piece.isMan) count++;
    }
    return count;
  }

  /// Deterministic compact key encoding every playable square and [sideToMove].
  /// Used for threefold repetition detection and AI evaluation caching.
  String positionKey(PlayerSide sideToMove) {
    final buffer = StringBuffer()..write(sideToMove == PlayerSide.light ? 'L:' : 'D:');
    for (int r = 0; r < size; r++) {
      final rowOffset = r * size;
      for (int c = 0; c < size; c++) {
        if (!rules.isPlayableSquare(r, c)) continue;
        final piece = _cells[rowOffset + c];
        buffer.write(piece == null ? '0' : piece.compactCode);
      }
    }
    return buffer.toString();
  }
}
