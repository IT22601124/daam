import 'package:daam/engine/game_engine.dart';
import 'package:daam/models/board.dart';
import 'package:daam/models/game_rules.dart';
import 'package:daam/models/game_state.dart';
import 'package:daam/models/move.dart';
import 'package:daam/models/piece.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = GameEngine();

  group('Board Setup (White Spaces) & Configurable Variants', () {
    test('Classic 12x12 Daam places 30 pieces per side on WHITE spaces of first 5 ranks', () {
      final state = engine.createInitialState();
      final board = state.board;

      expect(board.size, 12);
      expect(state.currentTurn, PlayerSide.light);
      expect(board.countPieces(PlayerSide.light), 30);
      expect(board.countPieces(PlayerSide.dark), 30);
      expect(board.countKings(PlayerSide.light), 0);
      expect(board.countKings(PlayerSide.dark), 0);

      // White spaces are (row + col) % 2 == 0 when bottom-left (11,0) is dark
      expect(board.isPlayableSquare(0, 0), isTrue);
      expect(board.isDarkSquare(0, 0), isFalse);
      expect(board.pieceAt(0, 0)?.side, PlayerSide.dark);

      expect(board.isPlayableSquare(11, 11), isTrue);
      expect(board.isDarkSquare(11, 11), isFalse);
      expect(board.pieceAt(11, 11)?.side, PlayerSide.light);

      // Dark squares must be empty
      expect(board.isDarkSquare(11, 0), isTrue);
      expect(board.isPlayableSquare(11, 0), isFalse);
      expect(board.pieceAt(11, 0), isNull);

      // Middle rows 5 and 6 must be completely empty
      for (int r = 5; r <= 6; r++) {
        for (int c = 0; c < 12; c++) {
          expect(board.pieceAt(r, c), isNull);
        }
      }

      // Opening legal moves for Light: 6 front-row pieces on row 7 white spaces
      // (cols 1, 3, 5, 7, 9, 11 -> cols 1,3,5,7,9 each have 2 moves, col 11 has 1 = 11 moves)
      final openingMoves = engine.getLegalMoves(state);
      expect(openingMoves.length, 11);
      expect(openingMoves.every((m) => !m.isCapture), isTrue);
    });

    test('Configurable 10x10 and 8x8 variants initialize accurately', () {
      const engine10 = GameEngine(rules: GameRulesConfig.medium10x10());
      final state10 = engine10.createInitialState();
      expect(state10.board.size, 10);
      expect(state10.board.countPieces(PlayerSide.light), 20);
      expect(state10.board.countPieces(PlayerSide.dark), 20);
      expect(state10.board.isPlayableSquare(0, 0), isTrue);

      const engine8 = GameEngine(rules: GameRulesConfig.quick8x8());
      final state8 = engine8.createInitialState();
      expect(state8.board.size, 8);
      expect(state8.board.countPieces(PlayerSide.light), 12);
      expect(state8.board.countPieces(PlayerSide.dark), 12);
      expect(state8.board.isPlayableSquare(0, 0), isTrue);
    });
  });

  group('Regular Piece Movement & Captures', () {
    test('Regular pieces move diagonally forward ONLY (cannot move backward)', () {
      final board = Board.fromMap({
        const BoardPosition(6, 6): const Piece(id: 'L1', side: PlayerSide.light),
        const BoardPosition(0, 0): const Piece(id: 'D1', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final moves = engine.getLegalMoves(state);

      expect(moves.length, 2);
      expect(
        moves.map((m) => m.to).toSet(),
        {
          const BoardPosition(5, 5),
          const BoardPosition(5, 7),
        },
      );
    });

    test('Captures are optional by default so other pieces can still move freely', () {
      final board = Board.fromMap({
        // L1 can capture D1
        const BoardPosition(6, 4): const Piece(id: 'L1', side: PlayerSide.light),
        const BoardPosition(5, 5): const Piece(id: 'D1', side: PlayerSide.dark),
        // L2 has normal quiet moves and must NOT be locked out
        const BoardPosition(9, 1): const Piece(id: 'L2', side: PlayerSide.light),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final moves = engine.getLegalMoves(state);

      // L1 capture is available
      expect(
        moves.any((m) => m.from == const BoardPosition(6, 4) && m.isCapture),
        isTrue,
      );
      // L2 quiet moves are ALSO legal
      expect(
        moves.any((m) => m.from == const BoardPosition(9, 1) && !m.isCapture),
        isTrue,
      );
    });

    test('Multiple hops by one regular piece are allowed in one turn', () {
      final board = Board.fromMap({
        const BoardPosition(8, 6): const Piece(id: 'L1', side: PlayerSide.light),
        const BoardPosition(7, 7): const Piece(id: 'D1', side: PlayerSide.dark),
        const BoardPosition(5, 7): const Piece(id: 'D2', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final captures =
          engine.getLegalMoves(state).where((m) => m.isCapture).toList();

      // Both single hop (to 6,8) and double hop (to 4,6) are legal when optional
      expect(captures.any((m) => m.captureCount == 1 && m.to == const BoardPosition(6, 8)), isTrue);
      expect(
        captures.any(
          (m) =>
              m.captureCount == 2 &&
              m.to == const BoardPosition(4, 6) &&
              m.capturedPositions.length == 2,
        ),
        isTrue,
      );
    });

    test('Delayed removal prevents re-jumping the same captured piece in a 4-piece loop', () {
      final board = Board.fromMap({
        const BoardPosition(6, 6): const Piece(id: 'L1', side: PlayerSide.light),
        const BoardPosition(5, 7): const Piece(id: 'D1', side: PlayerSide.dark),
        const BoardPosition(3, 7): const Piece(id: 'D2', side: PlayerSide.dark),
        const BoardPosition(3, 5): const Piece(id: 'D3', side: PlayerSide.dark),
        const BoardPosition(5, 5): const Piece(id: 'D4', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final fourCaptures = engine
          .getLegalMoves(state)
          .where((m) => m.captureCount == 4)
          .toList();

      expect(fourCaptures.length, 1);
      final nextState = engine.applyMove(state, fourCaptures.first);
      expect(nextState.board.countPieces(PlayerSide.dark), 0);
      expect(nextState.board.pieceAt(6, 6)?.id, 'L1');
      expect(nextState.status, GameStatus.lightWon);
      expect(nextState.endReason, GameEndReason.allPiecesCaptured);
    });

    test('Configurable mandatory + majority capture rule still enforces max captures when enabled', () {
      const mandatoryEngine = GameEngine(
        rules: GameRulesConfig(
          mandatoryCapture: true,
          majorityCapture: true,
        ),
      );
      final board = Board.fromMap({
        const BoardPosition(8, 2): const Piece(id: 'L1', side: PlayerSide.light),
        const BoardPosition(7, 3): const Piece(id: 'D1', side: PlayerSide.dark),
        const BoardPosition(8, 8): const Piece(id: 'L2', side: PlayerSide.light),
        const BoardPosition(7, 9): const Piece(id: 'D2', side: PlayerSide.dark),
        const BoardPosition(5, 9): const Piece(id: 'D3', side: PlayerSide.dark),
      }, rules: mandatoryEngine.rules);

      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final moves = mandatoryEngine.getLegalMoves(state);
      expect(moves.length, 1);
      expect(moves.first.from, const BoardPosition(8, 8));
      expect(moves.first.captureCount, 2);
    });
  });

  group('King (Dama) Promotion, Same-Diagonal Multi-Capture & Edge Rebound', () {
    test('Regular piece becomes a King upon reaching the opposite edge', () {
      final board = Board.fromMap({
        const BoardPosition(1, 3): const Piece(id: 'L1', side: PlayerSide.light),
        const BoardPosition(10, 10): const Piece(id: 'D1', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final promoMoves =
          engine.getLegalMoves(state).where((m) => m.to.row == 0).toList();

      expect(promoMoves.length, 2);
      expect(promoMoves.every((m) => m.promotesToKing), isTrue);

      final nextState = engine.applyMove(state, promoMoves.first);
      expect(nextState.board.pieceAtPos(promoMoves.first.to)?.isKing, isTrue);
    });

    test('King may capture multiple pieces along the SAME diagonal, but CANNOT turn mid-board', () {
      final board = Board.fromMap({
        // Light King at (10, 0) moving up-right (-1, +1)
        const BoardPosition(10, 0):
            const Piece(id: 'LK1', side: PlayerSide.light, type: PieceType.king),
        // Enemy 1 along up-right diagonal at (8, 2)
        const BoardPosition(8, 2): const Piece(id: 'D1', side: PlayerSide.dark),
        // Enemy 2 further along the SAME up-right diagonal at (5, 5)
        const BoardPosition(5, 5): const Piece(id: 'D2', side: PlayerSide.dark),
        // Enemy 3 on a perpendicular mid-board diagonal reachable from (6, 4)
        const BoardPosition(7, 5): const Piece(id: 'D3', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final captures =
          engine.getLegalMoves(state).where((m) => m.isCapture).toList();

      // MUST allow double capture of D1 (8,2) and D2 (5,5) along the SAME diagonal!
      expect(
        captures.any(
          (m) =>
              m.captureCount == 2 &&
              m.capturedPositions.contains(const BoardPosition(8, 2)) &&
              m.capturedPositions.contains(const BoardPosition(5, 5)),
        ),
        isTrue,
      );

      // MUST NOT allow turning mid-board at (6,4) to capture D3 (7,5)!
      expect(
        captures.any(
          (m) => m.capturedPositions.contains(const BoardPosition(7, 5)),
        ),
        isFalse,
      );
    });

    test('King CAN rebound along the next available diagonal when a capture brings it to an EDGE', () {
      final board = Board.fromMap({
        // Light King at (4, 4) captures D1 at (1, 7) -> lands on TOP EDGE (0, 8)!
        // From top edge (0, 8), it rebounds along (+1, +1) to capture D2 at (2, 10) -> lands on (3, 11)!
        const BoardPosition(4, 4):
            const Piece(id: 'LK1', side: PlayerSide.light, type: PieceType.king),
        const BoardPosition(1, 7): const Piece(id: 'D1', side: PlayerSide.dark),
        const BoardPosition(2, 10): const Piece(id: 'D2', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final captures =
          engine.getLegalMoves(state).where((m) => m.isCapture).toList();

      final reboundCapture = captures.where(
        (m) =>
            m.captureCount == 2 &&
            m.path.contains(const BoardPosition(0, 8)) &&
            m.to == const BoardPosition(3, 11),
      );
      expect(reboundCapture.length, 1);

      final nextState = engine.applyMove(state, reboundCapture.first);
      expect(nextState.board.countPieces(PlayerSide.dark), 0);
      expect(nextState.status, GameStatus.lightWon);
    });

    test('King edge rebound also works off the left/right edges of the board', () {
      final board = Board.fromMap({
        // Light King at (4, 4) captures D1 at (2, 2) -> lands on LEFT EDGE (0, 0)? No, (1,1) ->
        // Better: Light King at (6, 4) captures D1 at (4, 2) -> lands on LEFT EDGE (2, 0)!
        // Rebounds along (-1, +1) to capture D2 at (1, 1) -> lands on (0, 2)!
        const BoardPosition(6, 4):
            const Piece(id: 'LK1', side: PlayerSide.light, type: PieceType.king),
        const BoardPosition(4, 2): const Piece(id: 'D1', side: PlayerSide.dark),
        const BoardPosition(1, 1): const Piece(id: 'D2', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final captures =
          engine.getLegalMoves(state).where((m) => m.isCapture).toList();

      expect(
        captures.any(
          (m) =>
              m.captureCount == 2 &&
              m.path.contains(const BoardPosition(2, 0)) &&
              m.to == const BoardPosition(0, 2),
        ),
        isTrue,
      );
    });

    test('King cannot hop over friendly pieces', () {
      final board = Board.fromMap({
        const BoardPosition(8, 2):
            const Piece(id: 'LK1', side: PlayerSide.light, type: PieceType.king),
        const BoardPosition(6, 4):
            const Piece(id: 'L2', side: PlayerSide.light),
        const BoardPosition(4, 6): const Piece(id: 'D1', side: PlayerSide.dark),
      });
      final state = GameState(board: board, currentTurn: PlayerSide.light);
      final kingMoves = engine.getLegalMovesForPosition(
        state,
        const BoardPosition(8, 2),
      );

      // Cannot land on or jump past friendly piece at (6, 4)
      expect(kingMoves.any((m) => m.to == const BoardPosition(6, 4)), isFalse);
      expect(kingMoves.any((m) => m.to == const BoardPosition(5, 5)), isFalse);
      expect(kingMoves.any((m) => m.isCapture), isFalse);
    });
  });

  group('Win, Draw & Illegal Move Detection', () {
    test('Threefold position repetition results in a draw', () {
      final board = Board.fromMap({
        const BoardPosition(11, 11):
            const Piece(id: 'LK1', side: PlayerSide.light, type: PieceType.king),
        const BoardPosition(0, 4):
            const Piece(id: 'DK1', side: PlayerSide.dark, type: PieceType.king),
      });
      final startKey = board.positionKey(PlayerSide.light);
      var state = GameState(
        board: board,
        currentTurn: PlayerSide.light,
        positionCounts: {startKey: 1},
      );

      const lOut = Move(
        from: BoardPosition(11, 11),
        to: BoardPosition(10, 10),
        path: [BoardPosition(11, 11), BoardPosition(10, 10)],
      );
      const dOut = Move(
        from: BoardPosition(0, 4),
        to: BoardPosition(1, 5),
        path: [BoardPosition(0, 4), BoardPosition(1, 5)],
      );
      const lBack = Move(
        from: BoardPosition(10, 10),
        to: BoardPosition(11, 11),
        path: [BoardPosition(10, 10), BoardPosition(11, 11)],
      );
      const dBack = Move(
        from: BoardPosition(1, 5),
        to: BoardPosition(0, 4),
        path: [BoardPosition(1, 5), BoardPosition(0, 4)],
      );

      state = engine.applyMove(state, lOut);
      state = engine.applyMove(state, dOut);
      state = engine.applyMove(state, lBack);
      state = engine.applyMove(state, dBack);
      expect(state.status, GameStatus.playing);

      state = engine.applyMove(state, lOut);
      state = engine.applyMove(state, dOut);
      state = engine.applyMove(state, lBack);
      state = engine.applyMove(state, dBack);
      expect(state.status, GameStatus.draw);
      expect(state.endReason, GameEndReason.threefoldRepetition);
    });

    test('Illegal move onto non-adjacent or occupied square throws ArgumentError', () {
      final state = engine.createInitialState();
      const illegalJump = Move(
        from: BoardPosition(7, 1),
        to: BoardPosition(5, 3),
        path: [BoardPosition(7, 1), BoardPosition(5, 3)],
      );

      expect(
        () => engine.applyMove(state, illegalJump),
        throwsArgumentError,
      );
    });
  });
}
