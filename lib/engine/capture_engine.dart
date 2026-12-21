import '../models/board.dart';
import '../models/game_rules.dart';
import '../models/move.dart';
import '../models/piece.dart';

/// Generates all legal single-hop and multi-hop capture sequences according to
/// the configured [GameRulesConfig].
///
/// Enforces the confirmed Sri Lankan Daam capture rules:
/// - Regular pieces hop diagonally forward or backward over adjacent opponent
///   pieces into an empty space beyond, with multiple hops allowed in one turn.
/// - Flying Kings capture proceeding along a diagonal in one direction as long
///   as the space immediately beyond the target opponent piece is empty.
/// - Multiple captures for a King may ONLY continue along the SAME diagonal,
///   EXCEPT when a capture lands on an edge of the board, allowing another
///   capture along the next available (reflected) diagonal.
/// - Delayed removal prevents jumping the same opponent piece twice in one turn.
class CaptureEngine {
  const CaptureEngine();

  static const List<List<int>> _allDiagonals = [
    [-1, -1],
    [-1, 1],
    [1, -1],
    [1, 1],
  ];

  /// Returns all legal capture moves for [side] on [board].
  List<Move> generateCaptures(Board board, PlayerSide side) {
    final List<Move> allCaptures = [];

    for (final entry in board.piecesFor(side)) {
      final pieceCaptures = _generateCapturesForPiece(
        board: board,
        origin: entry.key,
        piece: entry.value,
      );
      allCaptures.addAll(pieceCaptures);
    }

    if (allCaptures.isEmpty) return const [];

    // Deduplicate identical (from, to, capturedSet) captures (e.g. when a King
    // passes through multiple empty squares along the same diagonal between two targets).
    final deduped = _deduplicateCaptures(allCaptures);

    if (!board.rules.majorityCapture) {
      return deduped;
    }

    int maxCount = 0;
    for (final move in deduped) {
      if (move.captureCount > maxCount) {
        maxCount = move.captureCount;
      }
    }

    return deduped
        .where((move) => move.captureCount == maxCount)
        .toList(growable: false);
  }

  /// Generates all legal capture sequences starting from [origin].
  List<Move> generateCapturesForPosition(Board board, BoardPosition origin) {
    final piece = board.pieceAtPos(origin);
    if (piece == null) return const [];
    return _deduplicateCaptures(
      _generateCapturesForPiece(
        board: board,
        origin: origin,
        piece: piece,
      ),
    );
  }

  List<Move> _generateCapturesForPiece({
    required Board board,
    required BoardPosition origin,
    required Piece piece,
  }) {
    final List<Move> results = [];
    _dfsCapture(
      board: board,
      rules: board.rules,
      origin: origin,
      currentPos: origin,
      piece: piece,
      lastDirection: null,
      path: [origin],
      captured: [],
      capturedSet: <BoardPosition>{},
      results: results,
    );
    return results;
  }

  void _dfsCapture({
    required Board board,
    required GameRulesConfig rules,
    required BoardPosition origin,
    required BoardPosition currentPos,
    required Piece piece,
    required List<int>? lastDirection,
    required List<BoardPosition> path,
    required List<BoardPosition> captured,
    required Set<BoardPosition> capturedSet,
    required List<Move> results,
  }) {
    // When captures are optional ("multiple hops are allowed"), players may also
    // choose to stop after any valid capture hop in the chain.
    if (!rules.mandatoryCapture && captured.isNotEmpty) {
      final promotes =
          piece.isMan && currentPos.row == rules.promotionRowFor(piece.side);
      results.add(
        Move(
          from: origin,
          to: currentPos,
          path: List<BoardPosition>.unmodifiable(path),
          capturedPositions: List<BoardPosition>.unmodifiable(captured),
          promotesToKing: promotes,
        ),
      );
    }

    bool foundContinuation = false;

    if (piece.isKing && rules.flyingKing) {
      foundContinuation = _searchFlyingKingCaptures(
        board: board,
        rules: rules,
        origin: origin,
        currentPos: currentPos,
        piece: piece,
        lastDirection: lastDirection,
        path: path,
        captured: captured,
        capturedSet: capturedSet,
        results: results,
      );
    } else {
      foundContinuation = _searchSingleStepCaptures(
        board: board,
        rules: rules,
        origin: origin,
        currentPos: currentPos,
        piece: piece,
        path: path,
        captured: captured,
        capturedSet: capturedSet,
        results: results,
      );
    }

    // When mandatory capture is active, emit only terminal (complete) chains.
    if (rules.mandatoryCapture && !foundContinuation && captured.isNotEmpty) {
      final promotes =
          piece.isMan && currentPos.row == rules.promotionRowFor(piece.side);
      results.add(
        Move(
          from: origin,
          to: currentPos,
          path: List<BoardPosition>.unmodifiable(path),
          capturedPositions: List<BoardPosition>.unmodifiable(captured),
          promotesToKing: promotes,
        ),
      );
    }
  }

  bool _searchSingleStepCaptures({
    required Board board,
    required GameRulesConfig rules,
    required BoardPosition origin,
    required BoardPosition currentPos,
    required Piece piece,
    required List<BoardPosition> path,
    required List<BoardPosition> captured,
    required Set<BoardPosition> capturedSet,
    required List<Move> results,
  }) {
    final directions = (piece.isKing || rules.menCaptureBackward)
        ? _allDiagonals
        : [
            [rules.forwardRowDelta(piece.side), -1],
            [rules.forwardRowDelta(piece.side), 1],
          ];

    bool found = false;
    for (final dir in directions) {
      final midRow = currentPos.row + dir[0];
      final midCol = currentPos.col + dir[1];
      final landRow = currentPos.row + dir[0] * 2;
      final landCol = currentPos.col + dir[1] * 2;

      if (!board.isInside(landRow, landCol)) continue;

      final midPos = BoardPosition(midRow, midCol);
      final landPos = BoardPosition(landRow, landCol);

      final midPiece = board.pieceAt(midRow, midCol);
      if (midPiece == null || midPiece.side == piece.side) continue;
      if (capturedSet.contains(midPos)) continue;

      if (!_isSquareVacantDuringTurn(board, landPos, origin, capturedSet)) {
        continue;
      }

      found = true;
      path.add(landPos);
      captured.add(midPos);
      capturedSet.add(midPos);

      final nextPiece = (!rules.promoteOnlyAtTurnEnd &&
              piece.isMan &&
              landPos.row == rules.promotionRowFor(piece.side))
          ? piece.promote()
          : piece;

      _dfsCapture(
        board: board,
        rules: rules,
        origin: origin,
        currentPos: landPos,
        piece: nextPiece,
        lastDirection: dir,
        path: path,
        captured: captured,
        capturedSet: capturedSet,
        results: results,
      );

      path.removeLast();
      captured.removeLast();
      capturedSet.remove(midPos);
    }

    return found;
  }

  bool _searchFlyingKingCaptures({
    required Board board,
    required GameRulesConfig rules,
    required BoardPosition origin,
    required BoardPosition currentPos,
    required Piece piece,
    required List<int>? lastDirection,
    required List<BoardPosition> path,
    required List<BoardPosition> captured,
    required Set<BoardPosition> capturedSet,
    required List<Move> results,
  }) {
    // Determine which diagonal directions are legal from currentPos:
    // - On the first capture (lastDirection == null): all 4 diagonals.
    // - On subsequent captures when kingSameDiagonalOrEdgeRebound is true:
    //     * Normally ONLY the same diagonal direction [lastDirection].
    //     * EXCEPT if currentPos is on an edge of the board, the King may
    //       rebound onto the next available perpendicular diagonal!
    final List<List<int>> allowedDirections;
    if (lastDirection == null || !rules.kingSameDiagonalOrEdgeRebound) {
      allowedDirections = _allDiagonals;
    } else if (rules.isBoardEdge(currentPos.row, currentPos.col)) {
      final dr = lastDirection[0];
      final dc = lastDirection[1];
      allowedDirections = [
        [-dr, dc],
        [dr, -dc],
      ];
    } else {
      allowedDirections = [lastDirection];
    }

    bool found = false;

    for (final dir in allowedDirections) {
      final dr = dir[0];
      final dc = dir[1];
      int r = currentPos.row + dr;
      int c = currentPos.col + dc;

      BoardPosition? targetEnemy;

      // Step 1: Slide along empty squares until encountering the first piece.
      while (board.isInside(r, c)) {
        final scanPos = BoardPosition(r, c);
        if (_isSquareVacantDuringTurn(board, scanPos, origin, capturedSet)) {
          r += dr;
          c += dc;
          continue;
        }

        final occupant = board.pieceAt(r, c);
        if (occupant != null &&
            occupant.side != piece.side &&
            !capturedSet.contains(scanPos)) {
          targetEnemy = scanPos;
        }
        // Cannot hop over friendly pieces or non-captured opponent pieces.
        break;
      }

      if (targetEnemy == null) continue;

      // Step 2: Check consecutive empty landing squares beyond targetEnemy.
      int landR = targetEnemy.row + dr;
      int landC = targetEnemy.col + dc;
      while (board.isInside(landR, landC)) {
        final landPos = BoardPosition(landR, landC);
        if (!_isSquareVacantDuringTurn(board, landPos, origin, capturedSet)) {
          break;
        }

        found = true;
        path.add(landPos);
        captured.add(targetEnemy);
        capturedSet.add(targetEnemy);

        _dfsCapture(
          board: board,
          rules: rules,
          origin: origin,
          currentPos: landPos,
          piece: piece,
          lastDirection: dir,
          path: path,
          captured: captured,
          capturedSet: capturedSet,
          results: results,
        );

        path.removeLast();
        captured.removeLast();
        capturedSet.remove(targetEnemy);

        landR += dr;
        landC += dc;
      }
    }

    return found;
  }

  /// Checks whether [pos] is empty during an in-progress multi-jump turn.
  bool _isSquareVacantDuringTurn(
    Board board,
    BoardPosition pos,
    BoardPosition origin,
    Set<BoardPosition> capturedSet,
  ) {
    if (pos == origin) return true;
    if (!board.rules.delayedCaptureRemoval && capturedSet.contains(pos)) {
      return true;
    }
    return board.pieceAtPos(pos) == null;
  }

  /// Deduplicates moves with identical start, destination, and captured pieces,
  /// keeping the cleanest path.
  List<Move> _deduplicateCaptures(List<Move> moves) {
    final Map<String, Move> unique = {};
    for (final move in moves) {
      final sortedCaps = move.capturedPositions
          .map((p) => '${p.row}_${p.col}')
          .toList()
        ..sort();
      final key =
          '${move.from.row}_${move.from.col}->${move.to.row}_${move.to.col}|${sortedCaps.join(",")}';
      unique.putIfAbsent(key, () => move);
    }
    return unique.values.toList(growable: false);
  }
}
