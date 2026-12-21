import 'dart:math' as math;

import 'package:daam/ai/ai_player.dart';
import 'package:daam/engine/game_engine.dart';
import 'package:daam/models/board.dart';
import 'package:daam/models/difficulty.dart';
import 'package:daam/models/move.dart';
import 'package:daam/models/piece.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = GameEngine();
  const ai = AiPlayer();

  group('AI Player Legal Move & Tactical Tests', () {
    for (final difficulty in AiDifficulty.values) {
      test('${difficulty.title} AI always chooses a legal opening move', () {
        var state = engine.createInitialState();
        final humanMoves = engine.getLegalMoves(state);
        state = engine.applyMove(state, humanMoves.first);

        final move = ai.chooseMoveSync(
          board: state.board,
          aiSide: state.currentTurn,
          difficulty: difficulty,
          random: math.Random(42),
        );

        expect(move, isNotNull);
        expect(engine.getLegalMoves(state), contains(move));

        final nextState = engine.applyMove(state, move!);
        expect(nextState.currentTurn, PlayerSide.light);
      });
    }

    test('AI prefers multi-hop capture over single capture across difficulties', () {
      final board = Board.fromMap({
        // Defender behind D1 so L1 cannot counter-capture and race to promotion
        const BoardPosition(2, 0): const Piece(id: 'D0', side: PlayerSide.dark),
        // Dark piece D1 can capture 1 Light man
        const BoardPosition(3, 1): const Piece(id: 'D1', side: PlayerSide.dark),
        const BoardPosition(4, 2): const Piece(id: 'L1', side: PlayerSide.light),

        // Dark piece D2 can capture 2 Light men in one turn
        const BoardPosition(3, 7): const Piece(id: 'D2', side: PlayerSide.dark),
        const BoardPosition(4, 6): const Piece(id: 'L2', side: PlayerSide.light),
        const BoardPosition(6, 6): const Piece(id: 'L3', side: PlayerSide.light),
      });

      for (final difficulty in AiDifficulty.values) {
        final move = ai.chooseMoveSync(
          board: board,
          aiSide: PlayerSide.dark,
          difficulty: difficulty,
          random: math.Random(7),
        );
        expect(move, isNotNull);
        expect(
          move!.from,
          const BoardPosition(3, 7),
          reason: 'difficulty=${difficulty.title}, move=$move',
        );
        expect(
          move.captureCount,
          2,
          reason: 'difficulty=${difficulty.title}, move=$move',
        );
      }
    });

    test('Hard AI avoids walking into an obvious immediate blunder', () {
      // Dark at (5, 5) must avoid moving to (6, 6) where Light at (7, 7) jumps it
      final board = Board.fromMap({
        const BoardPosition(5, 5): const Piece(id: 'D1', side: PlayerSide.dark),
        const BoardPosition(7, 7): const Piece(id: 'L1', side: PlayerSide.light),
        const BoardPosition(11, 11): const Piece(id: 'L2', side: PlayerSide.light),
      });

      final move = ai.chooseMoveSync(
        board: board,
        aiSide: PlayerSide.dark,
        difficulty: AiDifficulty.hard,
        random: math.Random(1),
      );

      expect(move, isNotNull);
      expect(move!.to, isNot(const BoardPosition(6, 6)));
    });

    test('Async AI execution returns a legal move', () async {
      var state = engine.createInitialState();
      state = engine.applyMove(state, engine.getLegalMoves(state).first);

      final move = await ai.chooseMove(
        state: state,
        difficulty: AiDifficulty.hard,
      );

      expect(move, isNotNull);
      expect(engine.getLegalMoves(state), contains(move));
    });
  });
}
