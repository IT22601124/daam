import 'board.dart';
import 'game_rules.dart';
import 'move.dart';
import 'piece.dart';

/// Current lifecycle status of a Daam match.
enum GameStatus {
  playing,
  lightWon,
  darkWon,
  draw,
}

/// Specific reason a match ended.
enum GameEndReason {
  none,
  allPiecesCaptured,
  noLegalMoves,
  threefoldRepetition,
  kingOnlyMoveLimit,
}

extension GameEndReasonX on GameEndReason {
  String get description {
    switch (this) {
      case GameEndReason.none:
        return '';
      case GameEndReason.allPiecesCaptured:
        return 'All opponent pieces were captured.';
      case GameEndReason.noLegalMoves:
        return 'No legal moves remaining.';
      case GameEndReason.threefoldRepetition:
        return 'Draw by threefold position repetition.';
      case GameEndReason.kingOnlyMoveLimit:
        return 'Draw after 40 king-only moves without a capture.';
    }
  }
}

/// Immutable state of an entire Daam match.
///
/// Keeping [GameState] pure and immutable guarantees clean Undo support,
/// deterministic rule-engine testing, and future online state synchronization.
class GameState {
  const GameState({
    required this.board,
    required this.currentTurn,
    this.status = GameStatus.playing,
    this.endReason = GameEndReason.none,
    this.lightCapturedCount = 0,
    this.darkCapturedCount = 0,
    this.kingOnlyPlies = 0,
    this.positionCounts = const {},
    this.lastMove,
    this.moveHistory = const [],
  });

  /// Creates the initial state for a new match.
  factory GameState.initial({
    GameRulesConfig rules = const GameRulesConfig.classicSriLankan(),
  }) {
    final board = Board.initial(rules: rules);
    final initialKey = board.positionKey(rules.startingPlayer);
    return GameState(
      board: board,
      currentTurn: rules.startingPlayer,
      positionCounts: {initialKey: 1},
    );
  }

  final Board board;
  final PlayerSide currentTurn;
  final GameStatus status;
  final GameEndReason endReason;

  /// Total dark pieces captured by Light (Human).
  final int lightCapturedCount;

  /// Total light pieces captured by Dark (AI).
  final int darkCapturedCount;

  /// Consecutive half-moves where only a King moved and no capture occurred.
  final int kingOnlyPlies;

  /// Repetition frequency map keyed by [Board.positionKey].
  final Map<String, int> positionCounts;

  /// Most recent completed move, if any.
  final Move? lastMove;

  /// Complete chronological history of moves in this match.
  final List<Move> moveHistory;

  bool get isGameOver => status != GameStatus.playing;

  PlayerSide? get winner {
    switch (status) {
      case GameStatus.lightWon:
        return PlayerSide.light;
      case GameStatus.darkWon:
        return PlayerSide.dark;
      case GameStatus.playing:
      case GameStatus.draw:
        return null;
    }
  }

  GameRulesConfig get rules => board.rules;

  GameState copyWith({
    Board? board,
    PlayerSide? currentTurn,
    GameStatus? status,
    GameEndReason? endReason,
    int? lightCapturedCount,
    int? darkCapturedCount,
    int? kingOnlyPlies,
    Map<String, int>? positionCounts,
    Move? lastMove,
    bool clearLastMove = false,
    List<Move>? moveHistory,
  }) {
    return GameState(
      board: board ?? this.board,
      currentTurn: currentTurn ?? this.currentTurn,
      status: status ?? this.status,
      endReason: endReason ?? this.endReason,
      lightCapturedCount: lightCapturedCount ?? this.lightCapturedCount,
      darkCapturedCount: darkCapturedCount ?? this.darkCapturedCount,
      kingOnlyPlies: kingOnlyPlies ?? this.kingOnlyPlies,
      positionCounts: positionCounts ?? this.positionCounts,
      lastMove: clearLastMove ? null : (lastMove ?? this.lastMove),
      moveHistory: moveHistory ?? this.moveHistory,
    );
  }
}
