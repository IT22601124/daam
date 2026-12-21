/// Represents the two players on the Daam board.
///
/// By confirmed Sri Lankan Daam rules:
/// - [light] is the Human player (bottom rows, moves upward, moves first).
/// - [dark] is the Computer / AI player (top rows, moves downward).
enum PlayerSide {
  light,
  dark,
}

extension PlayerSideX on PlayerSide {
  PlayerSide get opponent =>
      this == PlayerSide.light ? PlayerSide.dark : PlayerSide.light;

  String get displayName => this == PlayerSide.light ? 'You (Light)' : 'AI (Dark)';

  String get shortName => this == PlayerSide.light ? 'Light' : 'Dark';
}

/// Piece rank in Sri Lankan Daam.
enum PieceType {
  /// Standard piece ("man"): moves 1 square diagonally forward,
  /// captures forward or backward.
  man,

  /// Promoted King ("Dama"): flying diagonal movement and long-range captures.
  king,
}

/// Immutable representation of a single piece on the Daam board.
class Piece {
  const Piece({
    required this.id,
    required this.side,
    this.type = PieceType.man,
  });

  /// Stable identifier for smooth UI animations and move tracking.
  final String id;

  /// Which player owns this piece.
  final PlayerSide side;

  /// Whether this piece is a regular man or a promoted King (Dama).
  final PieceType type;

  bool get isKing => type == PieceType.king;
  bool get isMan => type == PieceType.man;

  /// Compact integer representation used for fast board hashing.
  int get compactCode {
    if (side == PlayerSide.light) {
      return isKing ? 2 : 1;
    }
    return isKing ? 4 : 3;
  }

  /// Returns a promoted King copy of this piece.
  Piece promote() => Piece(id: id, side: side, type: PieceType.king);

  Map<String, dynamic> toJson() => {
        'id': id,
        'side': side.name,
        'type': type.name,
      };

  factory Piece.fromJson(Map<String, dynamic> json) => Piece(
        id: json['id'] as String,
        side: PlayerSide.values.byName(json['side'] as String),
        type: PieceType.values.byName(json['type'] as String),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Piece &&
          id == other.id &&
          side == other.side &&
          type == other.type;

  @override
  int get hashCode => Object.hash(id, side, type);

  @override
  String toString() => 'Piece($id, ${side.name}, ${type.name})';
}
