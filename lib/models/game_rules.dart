import 'piece.dart';

/// Configurable rule specification for Sri Lankan Daam.
///
/// The default constructor reflects the confirmed rules:
/// - 12x12 checkered board, 30 pieces per player on the WHITE spaces of the
///   first 5 ranks on each side
/// - Regular pieces move diagonally forward only (cannot move backward)
/// - Opponent pieces are captured by hopping over them; multiple hops allowed
/// - Optional captures by default (configurable via Settings)
/// - Promotion upon reaching the opposite edge of the board
/// - Flying Kings capture along one diagonal direction; multiple King captures
///   continue along the same diagonal only, EXCEPT when a capture lands on an
///   edge of the board, allowing rebound capture along the next available diagonal
/// - Win by capturing all opponent pieces (or leaving opponent no legal moves)
class GameRulesConfig {
  const GameRulesConfig({
    this.boardSize = 12,
    this.startingRowsPerPlayer = 5,
    this.bottomLeftDark = true,
    this.playOnLightSquares = true,
    this.menMoveBackward = false,
    this.menCaptureBackward = true,
    this.mandatoryCapture = false,
    this.majorityCapture = false,
    this.flyingKing = true,
    this.kingSameDiagonalOrEdgeRebound = true,
    this.promoteOnlyAtTurnEnd = true,
    this.delayedCaptureRemoval = true,
    this.maxKingOnlyPlies = 40,
    this.repetitionDrawCount = 3,
    this.startingPlayer = PlayerSide.light,
  });

  /// Confirmed 12x12 Sri Lankan Daam rules (30 pieces per player on white spaces).
  const GameRulesConfig.classicSriLankan()
      : boardSize = 12,
        startingRowsPerPlayer = 5,
        bottomLeftDark = true,
        playOnLightSquares = true,
        menMoveBackward = false,
        menCaptureBackward = true,
        mandatoryCapture = false,
        majorityCapture = false,
        flyingKing = true,
        kingSameDiagonalOrEdgeRebound = true,
        promoteOnlyAtTurnEnd = true,
        delayedCaptureRemoval = true,
        maxKingOnlyPlies = 40,
        repetitionDrawCount = 3,
        startingPlayer = PlayerSide.light;

  /// Configurable 10x10 variant (20 pieces per player).
  const GameRulesConfig.medium10x10()
      : boardSize = 10,
        startingRowsPerPlayer = 4,
        bottomLeftDark = true,
        playOnLightSquares = true,
        menMoveBackward = false,
        menCaptureBackward = true,
        mandatoryCapture = false,
        majorityCapture = false,
        flyingKing = true,
        kingSameDiagonalOrEdgeRebound = true,
        promoteOnlyAtTurnEnd = true,
        delayedCaptureRemoval = true,
        maxKingOnlyPlies = 40,
        repetitionDrawCount = 3,
        startingPlayer = PlayerSide.light;

  /// Configurable 8x8 quick variant (12 pieces per player).
  const GameRulesConfig.quick8x8()
      : boardSize = 8,
        startingRowsPerPlayer = 3,
        bottomLeftDark = true,
        playOnLightSquares = true,
        menMoveBackward = false,
        menCaptureBackward = true,
        mandatoryCapture = false,
        majorityCapture = false,
        flyingKing = true,
        kingSameDiagonalOrEdgeRebound = true,
        promoteOnlyAtTurnEnd = true,
        delayedCaptureRemoval = true,
        maxKingOnlyPlies = 40,
        repetitionDrawCount = 3,
        startingPlayer = PlayerSide.light;

  final int boardSize;
  final int startingRowsPerPlayer;
  final bool bottomLeftDark;

  /// True when pieces are placed and played on the white/light spaces.
  final bool playOnLightSquares;

  /// True when regular pieces may make quiet diagonal moves both forward & backward.
  final bool menMoveBackward;

  final bool menCaptureBackward;
  final bool mandatoryCapture;
  final bool majorityCapture;
  final bool flyingKing;

  /// True when King multi-captures may only continue along the same diagonal,
  /// except when landing on a board edge (rebounding onto the next diagonal).
  final bool kingSameDiagonalOrEdgeRebound;

  final bool promoteOnlyAtTurnEnd;
  final bool delayedCaptureRemoval;
  final int maxKingOnlyPlies;
  final int repetitionDrawCount;
  final PlayerSide startingPlayer;

  /// Returns true if `(row, col)` is visually a dark square.
  bool isDarkSquare(int row, int col) {
    final int darkParity = bottomLeftDark ? (boardSize - 1) % 2 : boardSize % 2;
    return (row + col) % 2 == darkParity;
  }

  /// Returns true if `(row, col)` is a playable square (white space by default).
  bool isPlayableSquare(int row, int col) {
    return playOnLightSquares ? !isDarkSquare(row, col) : isDarkSquare(row, col);
  }

  /// Returns true if `(row, col)` lies on any outer edge of the board.
  bool isBoardEdge(int row, int col) {
    return row == 0 ||
        row == boardSize - 1 ||
        col == 0 ||
        col == boardSize - 1;
  }

  /// Target opposite edge row where [side] promotes men to Kings.
  int promotionRowFor(PlayerSide side) =>
      side == PlayerSide.light ? 0 : boardSize - 1;

  /// Row direction for forward progress of [side].
  int forwardRowDelta(PlayerSide side) => side == PlayerSide.light ? -1 : 1;

  /// Number of pieces each side begins with under this configuration.
  int get initialPiecesPerPlayer => (boardSize ~/ 2) * startingRowsPerPlayer;

  Map<String, dynamic> toJson() => {
        'boardSize': boardSize,
        'startingRowsPerPlayer': startingRowsPerPlayer,
        'bottomLeftDark': bottomLeftDark,
        'playOnLightSquares': playOnLightSquares,
        'menMoveBackward': menMoveBackward,
        'menCaptureBackward': menCaptureBackward,
        'mandatoryCapture': mandatoryCapture,
        'majorityCapture': majorityCapture,
        'flyingKing': flyingKing,
        'kingSameDiagonalOrEdgeRebound': kingSameDiagonalOrEdgeRebound,
        'promoteOnlyAtTurnEnd': promoteOnlyAtTurnEnd,
        'delayedCaptureRemoval': delayedCaptureRemoval,
        'maxKingOnlyPlies': maxKingOnlyPlies,
        'repetitionDrawCount': repetitionDrawCount,
        'startingPlayer': startingPlayer.name,
      };
}
