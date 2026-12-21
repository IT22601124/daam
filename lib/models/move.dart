/// Immutable coordinate on the Daam board (0-indexed from top-left).
class BoardPosition {
  const BoardPosition(this.row, this.col);

  final int row;
  final int col;

  /// Human-readable algebraic label (e.g. A12 for top-left on a 12x12 board).
  String label(int boardSize) {
    final file = String.fromCharCode('A'.codeUnitAt(0) + col);
    final rank = boardSize - row;
    return '$file$rank';
  }

  Map<String, dynamic> toJson() => {'row': row, 'col': col};

  factory BoardPosition.fromJson(Map<String, dynamic> json) =>
      BoardPosition(json['row'] as int, json['col'] as int);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoardPosition && row == other.row && col == other.col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row,$col)';
}

/// Represents a complete legal turn move (either a quiet move or a single/multi-jump capture).
class Move {
  const Move({
    required this.from,
    required this.to,
    required this.path,
    this.capturedPositions = const [],
    this.promotesToKing = false,
  });

  /// Starting square of the moving piece.
  final BoardPosition from;

  /// Final landing square at the end of the turn.
  final BoardPosition to;

  /// Full ordered sequence of landing squares, beginning with [from] and ending with [to].
  /// For a quiet move: `[from, to]`.
  /// For a multi-capture: `[from, hop1, hop2, ..., to]`.
  final List<BoardPosition> path;

  /// Ordered list of opponent squares captured during this turn.
  final List<BoardPosition> capturedPositions;

  /// True if a regular man promotes to a King (Dama) upon completing this move.
  final bool promotesToKing;

  bool get isCapture => capturedPositions.isNotEmpty;
  int get captureCount => capturedPositions.length;
  int get hopCount => path.length - 1;

  /// Formats move notation (e.g., "C5-D6" or "C5xE7xG5").
  String notation(int boardSize) {
    final sep = isCapture ? 'x' : '-';
    return path.map((p) => p.label(boardSize)).join(sep);
  }

  Map<String, dynamic> toJson() => {
        'from': from.toJson(),
        'to': to.toJson(),
        'path': path.map((p) => p.toJson()).toList(),
        'capturedPositions': capturedPositions.map((p) => p.toJson()).toList(),
        'promotesToKing': promotesToKing,
      };

  factory Move.fromJson(Map<String, dynamic> json) => Move(
        from: BoardPosition.fromJson(json['from'] as Map<String, dynamic>),
        to: BoardPosition.fromJson(json['to'] as Map<String, dynamic>),
        path: (json['path'] as List)
            .map((e) => BoardPosition.fromJson(e as Map<String, dynamic>))
            .toList(),
        capturedPositions: (json['capturedPositions'] as List)
            .map((e) => BoardPosition.fromJson(e as Map<String, dynamic>))
            .toList(),
        promotesToKing: json['promotesToKing'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Move) return false;
    if (from != other.from ||
        to != other.to ||
        promotesToKing != other.promotesToKing ||
        path.length != other.path.length ||
        capturedPositions.length != other.capturedPositions.length) {
      return false;
    }
    for (int i = 0; i < path.length; i++) {
      if (path[i] != other.path[i]) return false;
    }
    for (int i = 0; i < capturedPositions.length; i++) {
      if (capturedPositions[i] != other.capturedPositions[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        from,
        to,
        promotesToKing,
        Object.hashAll(path),
        Object.hashAll(capturedPositions),
      );

  @override
  String toString() =>
      'Move(${path.join(isCapture ? "x" : "->")}${promotesToKing ? " [K]" : ""})';
}
