import 'game_state.dart';
import 'move.dart';
import 'piece.dart';

/// Lifecycle status of an online multiplayer room.
enum OnlineRoomStatus {
  waiting,
  playing,
  finished,
  abandoned,
}

/// Terminal reason for an online Daam match.
enum OnlineEndReason {
  none,
  allPiecesCaptured,
  noLegalMoves,
  threefoldRepetition,
  kingOnlyMoveLimit,
  resigned,
  timeout,
  abandoned,
}

extension OnlineEndReasonX on OnlineEndReason {
  static OnlineEndReason fromGameEndReason(GameEndReason reason) {
    switch (reason) {
      case GameEndReason.none:
        return OnlineEndReason.none;
      case GameEndReason.allPiecesCaptured:
        return OnlineEndReason.allPiecesCaptured;
      case GameEndReason.noLegalMoves:
        return OnlineEndReason.noLegalMoves;
      case GameEndReason.threefoldRepetition:
        return OnlineEndReason.threefoldRepetition;
      case GameEndReason.kingOnlyMoveLimit:
        return OnlineEndReason.kingOnlyMoveLimit;
    }
  }

  GameEndReason toGameEndReason() {
    switch (this) {
      case OnlineEndReason.allPiecesCaptured:
        return GameEndReason.allPiecesCaptured;
      case OnlineEndReason.noLegalMoves:
        return GameEndReason.noLegalMoves;
      case OnlineEndReason.threefoldRepetition:
        return GameEndReason.threefoldRepetition;
      case OnlineEndReason.kingOnlyMoveLimit:
        return GameEndReason.kingOnlyMoveLimit;
      case OnlineEndReason.none:
      case OnlineEndReason.resigned:
      case OnlineEndReason.timeout:
      case OnlineEndReason.abandoned:
        return GameEndReason.none;
    }
  }
}

/// Metadata & connection presence for one player seated in an online room.
class OnlinePlayerInfo {
  const OnlinePlayerInfo({
    required this.uid,
    required this.name,
    this.online = true,
    this.lastSeenMs = 0,
  });

  final String uid;
  final String name;
  final bool online;
  final int lastSeenMs;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'online': online,
        'lastSeenMs': lastSeenMs,
      };

  factory OnlinePlayerInfo.fromDynamic(Object? raw) {
    final map = _asMap(raw);
    return OnlinePlayerInfo(
      uid: map['uid']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Player',
      online: map['online'] == true,
      lastSeenMs: _asInt(map['lastSeenMs']),
    );
  }

  OnlinePlayerInfo copyWith({
    String? uid,
    String? name,
    bool? online,
    int? lastSeenMs,
  }) {
    return OnlinePlayerInfo(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      online: online ?? this.online,
      lastSeenMs: lastSeenMs ?? this.lastSeenMs,
    );
  }
}

/// A single serialized turn move stored inside `rooms/{roomCode}/moves/{index}`.
class OnlineMoveRecord {
  const OnlineMoveRecord({
    required this.index,
    required this.by,
    required this.move,
    this.timestampMs = 0,
  });

  final int index;
  final PlayerSide by;
  final Move move;
  final int timestampMs;

  Map<String, dynamic> toJson() => {
        'index': index,
        'by': by.name,
        'move': move.toJson(),
        'timestampMs': timestampMs,
      };

  factory OnlineMoveRecord.fromDynamic(Object? raw, {int fallbackIndex = 0}) {
    final map = _asMap(raw);
    final moveMap = _asMap(map['move']);
    return OnlineMoveRecord(
      index: _asInt(map['index'], fallback: fallbackIndex),
      by: _parseSide(map['by']) ?? PlayerSide.light,
      move: _moveFromDynamic(moveMap),
      timestampMs: _asInt(map['timestampMs']),
    );
  }
}

/// Complete real-time snapshot of an online Daam room.
class OnlineRoom {
  const OnlineRoom({
    required this.roomCode,
    required this.status,
    required this.mandatoryCapture,
    this.turnDurationSeconds = 60,
    this.lightPlayer,
    this.darkPlayer,
    this.currentTurn = PlayerSide.light,
    this.turnDeadlineMs = 0,
    this.moves = const [],
    this.winner,
    this.isDraw = false,
    this.endReason = OnlineEndReason.none,
    this.createdAtMs = 0,
  });

  final String roomCode;
  final OnlineRoomStatus status;
  final bool mandatoryCapture;
  final int turnDurationSeconds;
  final OnlinePlayerInfo? lightPlayer;
  final OnlinePlayerInfo? darkPlayer;
  final PlayerSide currentTurn;
  final int turnDeadlineMs;
  final List<OnlineMoveRecord> moves;
  final PlayerSide? winner;
  final bool isDraw;
  final OnlineEndReason endReason;
  final int createdAtMs;

  bool get isWaiting => status == OnlineRoomStatus.waiting;
  bool get isPlaying => status == OnlineRoomStatus.playing;
  bool get isFinished =>
      status == OnlineRoomStatus.finished ||
      status == OnlineRoomStatus.abandoned;

  PlayerSide? sideForUid(String? uid) {
    if (uid == null || uid.isEmpty) return null;
    if (lightPlayer?.uid == uid) return PlayerSide.light;
    if (darkPlayer?.uid == uid) return PlayerSide.dark;
    return null;
  }

  OnlinePlayerInfo? playerFor(PlayerSide side) =>
      side == PlayerSide.light ? lightPlayer : darkPlayer;

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'status': status.name,
        'mandatoryCapture': mandatoryCapture,
        'turnDurationSeconds': turnDurationSeconds,
        'players': {
          if (lightPlayer != null) 'light': lightPlayer!.toJson(),
          if (darkPlayer != null) 'dark': darkPlayer!.toJson(),
        },
        'currentTurn': currentTurn.name,
        'turnDeadlineMs': turnDeadlineMs,
        'moves': {
          for (final record in moves) '${record.index}': record.toJson(),
        },
        'winner': winner?.name,
        'isDraw': isDraw,
        'endReason': endReason.name,
        'createdAtMs': createdAtMs,
      };

  factory OnlineRoom.fromDynamic(String roomCode, Object? raw) {
    final map = _asMap(raw);
    final players = _asMap(map['players']);
    final lightRaw = players['light'];
    final darkRaw = players['dark'];

    final movesList = <OnlineMoveRecord>[];
    final movesRaw = map['moves'];
    if (movesRaw is List) {
      for (int i = 0; i < movesRaw.length; i++) {
        if (movesRaw[i] != null) {
          movesList.add(
            OnlineMoveRecord.fromDynamic(movesRaw[i], fallbackIndex: i),
          );
        }
      }
    } else if (movesRaw is Map) {
      final entries = movesRaw.entries.toList()
        ..sort(
          (a, b) => _asInt(a.key).compareTo(_asInt(b.key)),
        );
      for (final entry in entries) {
        if (entry.value != null) {
          movesList.add(
            OnlineMoveRecord.fromDynamic(
              entry.value,
              fallbackIndex: _asInt(entry.key),
            ),
          );
        }
      }
    }
    movesList.sort((a, b) => a.index.compareTo(b.index));

    return OnlineRoom(
      roomCode: map['roomCode']?.toString() ?? roomCode,
      status: _parseStatus(map['status']),
      mandatoryCapture: map['mandatoryCapture'] == true,
      turnDurationSeconds: _asInt(map['turnDurationSeconds'], fallback: 60),
      lightPlayer:
          lightRaw != null ? OnlinePlayerInfo.fromDynamic(lightRaw) : null,
      darkPlayer:
          darkRaw != null ? OnlinePlayerInfo.fromDynamic(darkRaw) : null,
      currentTurn: _parseSide(map['currentTurn']) ?? PlayerSide.light,
      turnDeadlineMs: _asInt(map['turnDeadlineMs']),
      moves: movesList,
      winner: _parseSide(map['winner']),
      isDraw: map['isDraw'] == true,
      endReason: _parseEndReason(map['endReason']),
      createdAtMs: _asInt(map['createdAtMs']),
    );
  }

  OnlineRoom copyWith({
    String? roomCode,
    OnlineRoomStatus? status,
    bool? mandatoryCapture,
    int? turnDurationSeconds,
    OnlinePlayerInfo? lightPlayer,
    OnlinePlayerInfo? darkPlayer,
    PlayerSide? currentTurn,
    int? turnDeadlineMs,
    List<OnlineMoveRecord>? moves,
    PlayerSide? winner,
    bool? isDraw,
    OnlineEndReason? endReason,
    int? createdAtMs,
  }) {
    return OnlineRoom(
      roomCode: roomCode ?? this.roomCode,
      status: status ?? this.status,
      mandatoryCapture: mandatoryCapture ?? this.mandatoryCapture,
      turnDurationSeconds: turnDurationSeconds ?? this.turnDurationSeconds,
      lightPlayer: lightPlayer ?? this.lightPlayer,
      darkPlayer: darkPlayer ?? this.darkPlayer,
      currentTurn: currentTurn ?? this.currentTurn,
      turnDeadlineMs: turnDeadlineMs ?? this.turnDeadlineMs,
      moves: moves ?? this.moves,
      winner: winner ?? this.winner,
      isDraw: isDraw ?? this.isDraw,
      endReason: endReason ?? this.endReason,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }
}

Map<String, dynamic> _asMap(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  return const {};
}

int _asInt(Object? raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw) ?? fallback;
  return fallback;
}

PlayerSide? _parseSide(Object? raw) {
  final str = raw?.toString();
  if (str == null || str.isEmpty) return null;
  for (final side in PlayerSide.values) {
    if (side.name == str) return side;
  }
  return null;
}

OnlineRoomStatus _parseStatus(Object? raw) {
  final str = raw?.toString();
  for (final s in OnlineRoomStatus.values) {
    if (s.name == str) return s;
  }
  return OnlineRoomStatus.waiting;
}

OnlineEndReason _parseEndReason(Object? raw) {
  final str = raw?.toString();
  for (final r in OnlineEndReason.values) {
    if (r.name == str) return r;
  }
  return OnlineEndReason.none;
}

BoardPosition _posFromDynamic(Object? raw) {
  final map = _asMap(raw);
  return BoardPosition(_asInt(map['row']), _asInt(map['col']));
}

Move _moveFromDynamic(Map<String, dynamic> map) {
  final pathRaw = map['path'];
  final path = <BoardPosition>[];
  if (pathRaw is List) {
    for (final item in pathRaw) {
      if (item != null) path.add(_posFromDynamic(item));
    }
  }

  final capRaw = map['capturedPositions'];
  final captured = <BoardPosition>[];
  if (capRaw is List) {
    for (final item in capRaw) {
      if (item != null) captured.add(_posFromDynamic(item));
    }
  }

  return Move(
    from: _posFromDynamic(map['from']),
    to: _posFromDynamic(map['to']),
    path: path,
    capturedPositions: captured,
    promotesToKing: map['promotesToKing'] == true,
  );
}
