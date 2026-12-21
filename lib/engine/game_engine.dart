import '../models/game_rules.dart';
import '../models/game_state.dart';
import '../models/move.dart';
import '../models/piece.dart';
import 'capture_engine.dart';
import 'move_validator.dart';
import 'winner_detector.dart';

/// Pure-Dart authoritative rule engine for Sri Lankan Daam.
///
/// Completely decoupled from Flutter UI, networking, and persistence so it can
/// power both offline AI play and future online Laravel/WebSocket multiplayer.
class GameEngine {
  const GameEngine({
    this.rules = const GameRulesConfig.classicSriLankan(),
    this.captureEngine = const CaptureEngine(),
    this.moveValidator = const MoveValidator(),
    this.winnerDetector = const WinnerDetector(),
  });

  final GameRulesConfig rules;
  final CaptureEngine captureEngine;
  final MoveValidator moveValidator;
  final WinnerDetector winnerDetector;

  /// Creates a fresh starting [GameState].
  GameState createInitialState() => GameState.initial(rules: rules);

  /// Returns every legal move available to [state.currentTurn].
  List<Move> getLegalMoves(GameState state) {
    if (state.isGameOver) return const [];
    return moveValidator.generateLegalMoves(state.board, state.currentTurn);
  }

  /// Returns legal moves starting at [origin] for the active player.
  List<Move> getLegalMovesForPosition(GameState state, BoardPosition origin) {
    if (state.isGameOver) return const [];
    return moveValidator.legalMovesFrom(
      state.board,
      state.currentTurn,
      origin,
    );
  }

  /// Returns the set of piece positions that have mandatory captures this turn.
  Set<BoardPosition> getMandatoryCaptureOrigins(GameState state) {
    if (state.isGameOver || !state.rules.mandatoryCapture) return const {};
    final captures = captureEngine.generateCaptures(
      state.board,
      state.currentTurn,
    );
    return captures.map((m) => m.from).toSet();
  }

  /// Validates and applies [move] to [state], returning the next [GameState].
  ///
  /// Throws an [ArgumentError] if the game is already over or if [move] is not
  /// a legal move for [state.currentTurn].
  GameState applyMove(GameState state, Move move) {
    if (state.isGameOver) {
      throw ArgumentError('Cannot apply a move after the game has ended.');
    }

    if (!moveValidator.isLegalMove(state.board, state.currentTurn, move)) {
      throw ArgumentError(
        'Illegal move $move for ${state.currentTurn.shortName}.',
      );
    }

    final movingPiece = state.board.pieceAtPos(move.from)!;
    final nextBoard = state.board.applyMove(move);
    final nextTurn = state.currentTurn.opponent;

    // Update captured piece totals
    final nextLightCaptured = state.lightCapturedCount +
        (state.currentTurn == PlayerSide.light ? move.captureCount : 0);
    final nextDarkCaptured = state.darkCapturedCount +
        (state.currentTurn == PlayerSide.dark ? move.captureCount : 0);

    // Update consecutive king-only quiet ply counter
    final nextKingOnlyPlies =
        (movingPiece.isKing && !move.isCapture) ? state.kingOnlyPlies + 1 : 0;

    // Update position repetition frequency map
    final nextKey = nextBoard.positionKey(nextTurn);
    final nextPositionCounts = Map<String, int>.of(state.positionCounts);
    nextPositionCounts[nextKey] = (nextPositionCounts[nextKey] ?? 0) + 1;

    // Evaluate win / draw conditions
    final outcome = winnerDetector.evaluate(
      board: nextBoard,
      nextTurn: nextTurn,
      kingOnlyPlies: nextKingOnlyPlies,
      positionCounts: nextPositionCounts,
      currentPositionKey: nextKey,
    );

    final nextHistory = List<Move>.unmodifiable([...state.moveHistory, move]);

    return GameState(
      board: nextBoard,
      currentTurn: nextTurn,
      status: outcome.status,
      endReason: outcome.reason,
      lightCapturedCount: nextLightCaptured,
      darkCapturedCount: nextDarkCaptured,
      kingOnlyPlies: nextKingOnlyPlies,
      positionCounts: Map<String, int>.unmodifiable(nextPositionCounts),
      lastMove: move,
      moveHistory: nextHistory,
    );
  }
}
