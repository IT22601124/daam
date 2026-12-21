import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/move.dart';
import '../models/online_match.dart';
import '../models/piece.dart';
import 'firebase_bootstrap.dart';

/// Machine-readable error codes for localized online multiplayer feedback.
enum OnlineMatchErrorCode {
  notConfigured,
  authFailed,
  roomNotFound,
  roomFull,
  roomAlreadyFinished,
  notYourTurn,
  networkError,
}

class OnlineMatchException implements Exception {
  const OnlineMatchException(this.code, [this.details]);

  final OnlineMatchErrorCode code;
  final String? details;

  @override
  String toString() => 'OnlineMatchException($code${details != null ? ": $details" : ""})';
}

/// Abstraction for online multiplayer rooms, matchmaking, move sync & presence.
///
/// Production uses [FirebaseOnlineMatchService]; tests can provide an in-memory
/// implementation to verify two-player synchronization deterministically.
abstract class OnlineMatchService {
  bool get isConfigured;
  String? get currentUid;

  Future<String> ensureSignedIn();

  Future<OnlineRoom> createRoom({
    required String playerName,
    required bool mandatoryCapture,
    int turnDurationSeconds = 60,
  });

  Future<OnlineRoom> joinRoom({
    required String roomCode,
    required String playerName,
  });

  Future<OnlineRoom?> fetchRoom(String roomCode);

  Future<OnlineRoom> findOrCreateQuickMatch({
    required String playerName,
    required bool mandatoryCapture,
    int turnDurationSeconds = 60,
  });

  Future<void> cancelQuickMatch();

  Stream<OnlineRoom?> watchRoom(String roomCode);

  Future<void> submitMove({
    required String roomCode,
    required PlayerSide by,
    required Move move,
    required int moveIndex,
    required PlayerSide nextTurn,
    required int turnDurationSeconds,
    bool isGameOver = false,
    PlayerSide? winner,
    bool isDraw = false,
    OnlineEndReason endReason = OnlineEndReason.none,
  });

  Future<void> resignMatch({
    required String roomCode,
    required PlayerSide resigningSide,
  });

  Future<void> claimTimeoutWin({
    required String roomCode,
    required PlayerSide winningSide,
  });

  Future<void> leaveWaitingRoom(String roomCode);

  Future<void> setPresence({
    required String roomCode,
    required PlayerSide side,
    required bool online,
  });

  void dispose();
}

/// Firebase Realtime Database + Anonymous Auth implementation for Daam online play.
class FirebaseOnlineMatchService implements OnlineMatchService {
  FirebaseOnlineMatchService({
    FirebaseAuth? auth,
    FirebaseDatabase? database,
  })  : _authOverride = auth,
        _databaseOverride = database;

  final FirebaseAuth? _authOverride;
  final FirebaseDatabase? _databaseOverride;
  final Random _random = Random.secure();

  static const int _quickMatchStaleMs = 120 * 1000;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseDatabase get _db => _databaseOverride ?? FirebaseDatabase.instance;

  @override
  bool get isConfigured =>
      _authOverride != null || _databaseOverride != null || FirebaseBootstrap.isReady;

  @override
  String? get currentUid {
    if (!isConfigured) return null;
    try {
      return _auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  void _requireConfigured() {
    if (!isConfigured) {
      throw const OnlineMatchException(OnlineMatchErrorCode.notConfigured);
    }
  }

  DatabaseReference _roomRef(String roomCode) => _db.ref('rooms/$roomCode');
  DatabaseReference _queueRef(bool mandatoryCapture) => _db.ref(
        'matchmaking_queue/${mandatoryCapture ? "mandatory" : "classic"}',
      );

  @override
  Future<String> ensureSignedIn() async {
    _requireConfigured();
    try {
      final existing = _auth.currentUser;
      if (existing != null) return existing.uid;
      final credential = await _auth.signInAnonymously();
      final uid = credential.user?.uid;
      if (uid == null || uid.isEmpty) {
        throw const OnlineMatchException(OnlineMatchErrorCode.authFailed);
      }
      return uid;
    } on OnlineMatchException {
      rethrow;
    } catch (e) {
      throw OnlineMatchException(OnlineMatchErrorCode.authFailed, e.toString());
    }
  }

  String _generateRoomCode() {
    final number = 100000 + _random.nextInt(900000);
    return '$number';
  }

  @override
  Future<OnlineRoom> createRoom({
    required String playerName,
    required bool mandatoryCapture,
    int turnDurationSeconds = 60,
  }) async {
    final uid = await ensureSignedIn();
    final sanitizedName =
        playerName.trim().isEmpty ? 'Player 1' : playerName.trim();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    for (int attempt = 0; attempt < 6; attempt++) {
      final code = _generateRoomCode();
      final ref = _roomRef(code);
      final room = OnlineRoom(
        roomCode: code,
        status: OnlineRoomStatus.waiting,
        mandatoryCapture: mandatoryCapture,
        turnDurationSeconds: turnDurationSeconds,
        lightPlayer: OnlinePlayerInfo(
          uid: uid,
          name: sanitizedName,
          online: true,
          lastSeenMs: nowMs,
        ),
        currentTurn: PlayerSide.light,
        turnDeadlineMs: 0,
        createdAtMs: nowMs,
      );

      try {
        final result = await ref.runTransaction((current) {
          if (current != null) {
            return Transaction.abort();
          }
          return Transaction.success(room.toJson());
        });

        if (result.committed) {
          await setPresence(roomCode: code, side: PlayerSide.light, online: true);
          return room;
        }
      } catch (e) {
        throw OnlineMatchException(
          OnlineMatchErrorCode.networkError,
          e.toString(),
        );
      }
    }

    throw const OnlineMatchException(
      OnlineMatchErrorCode.networkError,
      'Could not allocate a unique room code.',
    );
  }

  @override
  Future<OnlineRoom> joinRoom({
    required String roomCode,
    required String playerName,
  }) async {
    final uid = await ensureSignedIn();
    final code = roomCode.trim();
    if (code.isEmpty) {
      throw const OnlineMatchException(OnlineMatchErrorCode.roomNotFound);
    }

    final sanitizedName =
        playerName.trim().isEmpty ? 'Player 2' : playerName.trim();
    final ref = _roomRef(code);

    try {
      final snapshot = await ref.get();
      if (!snapshot.exists || snapshot.value == null) {
        throw const OnlineMatchException(OnlineMatchErrorCode.roomNotFound);
      }

      final existingRoom = OnlineRoom.fromDynamic(code, snapshot.value);
      // Allow rejoining if this UID is already seated in the room!
      final existingSide = existingRoom.sideForUid(uid);
      if (existingSide != null) {
        if (!existingRoom.isFinished) {
          await setPresence(roomCode: code, side: existingSide, online: true);
        }
        return existingRoom;
      }

      if (existingRoom.isFinished) {
        throw const OnlineMatchException(
          OnlineMatchErrorCode.roomAlreadyFinished,
        );
      }
      if (existingRoom.darkPlayer != null) {
        throw const OnlineMatchException(OnlineMatchErrorCode.roomFull);
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final deadlineMs = nowMs + existingRoom.turnDurationSeconds * 1000;

      final tx = await ref.runTransaction((current) {
        if (current == null) return Transaction.abort();
        final room = OnlineRoom.fromDynamic(code, current);
        if (room.isFinished || room.darkPlayer != null) {
          return Transaction.abort();
        }
        final updated = room.copyWith(
          status: OnlineRoomStatus.playing,
          darkPlayer: OnlinePlayerInfo(
            uid: uid,
            name: sanitizedName,
            online: true,
            lastSeenMs: nowMs,
          ),
          turnDeadlineMs: deadlineMs,
        );
        return Transaction.success(updated.toJson());
      });

      if (!tx.committed || tx.snapshot.value == null) {
        throw const OnlineMatchException(OnlineMatchErrorCode.roomFull);
      }

      await setPresence(roomCode: code, side: PlayerSide.dark, online: true);
      return OnlineRoom.fromDynamic(code, tx.snapshot.value);
    } on OnlineMatchException {
      rethrow;
    } catch (e) {
      throw OnlineMatchException(
        OnlineMatchErrorCode.networkError,
        e.toString(),
      );
    }
  }

  @override
  Future<OnlineRoom?> fetchRoom(String roomCode) async {
    _requireConfigured();
    final code = roomCode.trim();
    if (code.isEmpty) return null;
    try {
      final snapshot = await _roomRef(code).get();
      if (!snapshot.exists || snapshot.value == null) return null;
      return OnlineRoom.fromDynamic(code, snapshot.value);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<OnlineRoom> findOrCreateQuickMatch({
    required String playerName,
    required bool mandatoryCapture,
    int turnDurationSeconds = 60,
  }) async {
    final uid = await ensureSignedIn();
    final queue = _queueRef(mandatoryCapture);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    String? matchedRoomCode;

    try {
      // Check if an opponent is already waiting in the queue and claim them atomically.
      final tx = await queue.runTransaction((current) {
        if (current is Map) {
          final waitingUid = current['uid']?.toString() ?? '';
          final waitingCode = current['roomCode']?.toString() ?? '';
          final createdAt = (current['createdAtMs'] as num?)?.toInt() ?? 0;
          final isFresh = (nowMs - createdAt) < _quickMatchStaleMs;

          if (waitingUid.isNotEmpty &&
              waitingUid != uid &&
              waitingCode.isNotEmpty &&
              isFresh) {
            matchedRoomCode = waitingCode;
            return Transaction.success(null);
          }
        }
        return Transaction.abort();
      });

      if (tx.committed && matchedRoomCode != null) {
        try {
          return await joinRoom(
            roomCode: matchedRoomCode!,
            playerName: playerName,
          );
        } on OnlineMatchException {
          // Waiting room may have vanished right before joining; fall through to create.
        }
      }

      // Otherwise create a new waiting room and publish it in the queue.
      final room = await createRoom(
        playerName: playerName,
        mandatoryCapture: mandatoryCapture,
        turnDurationSeconds: turnDurationSeconds,
      );

      await queue.set({
        'uid': uid,
        'roomCode': room.roomCode,
        'createdAtMs': nowMs,
      });
      await queue.onDisconnect().remove();
      return room;
    } on OnlineMatchException {
      rethrow;
    } catch (e) {
      throw OnlineMatchException(
        OnlineMatchErrorCode.networkError,
        e.toString(),
      );
    }
  }

  @override
  Future<void> cancelQuickMatch() async {
    if (!isConfigured) return;
    final uid = currentUid;
    if (uid == null) return;
    for (final mandatory in [false, true]) {
      try {
        final queue = _queueRef(mandatory);
        await queue.runTransaction((current) {
          if (current is Map && current['uid']?.toString() == uid) {
            return Transaction.success(null);
          }
          return Transaction.abort();
        });
      } catch (_) {
        // Best-effort cleanup
      }
    }
  }

  @override
  Stream<OnlineRoom?> watchRoom(String roomCode) {
    _requireConfigured();
    return _roomRef(roomCode).onValue.map((event) {
      final value = event.snapshot.value;
      if (value == null) return null;
      return OnlineRoom.fromDynamic(roomCode, value);
    });
  }

  @override
  Future<void> submitMove({
    required String roomCode,
    required PlayerSide by,
    required Move move,
    required int moveIndex,
    required PlayerSide nextTurn,
    required int turnDurationSeconds,
    bool isGameOver = false,
    PlayerSide? winner,
    bool isDraw = false,
    OnlineEndReason endReason = OnlineEndReason.none,
  }) async {
    final uid = await ensureSignedIn();
    final ref = _roomRef(roomCode);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    try {
      final tx = await ref.runTransaction((current) {
        if (current == null) return Transaction.abort();
        final room = OnlineRoom.fromDynamic(roomCode, current);
        if (!room.isPlaying) return Transaction.abort();
        if (room.currentTurn != by) return Transaction.abort();
        if (room.sideForUid(uid) != by) return Transaction.abort();
        if (room.moves.length != moveIndex) return Transaction.abort();

        final nextMoves = [
          ...room.moves,
          OnlineMoveRecord(
            index: moveIndex,
            by: by,
            move: move,
            timestampMs: nowMs,
          ),
        ];

        final updated = room.copyWith(
          moves: nextMoves,
          currentTurn: nextTurn,
          turnDeadlineMs:
              isGameOver ? 0 : nowMs + turnDurationSeconds * 1000,
          status:
              isGameOver ? OnlineRoomStatus.finished : OnlineRoomStatus.playing,
          winner: isGameOver ? winner : null,
          isDraw: isGameOver && isDraw,
          endReason: isGameOver ? endReason : OnlineEndReason.none,
        );

        return Transaction.success(updated.toJson());
      });

      if (!tx.committed) {
        throw const OnlineMatchException(OnlineMatchErrorCode.notYourTurn);
      }
    } on OnlineMatchException {
      rethrow;
    } catch (e) {
      throw OnlineMatchException(
        OnlineMatchErrorCode.networkError,
        e.toString(),
      );
    }
  }

  @override
  Future<void> resignMatch({
    required String roomCode,
    required PlayerSide resigningSide,
  }) async {
    await ensureSignedIn();
    final ref = _roomRef(roomCode);
    try {
      await ref.runTransaction((current) {
        if (current == null) return Transaction.abort();
        final room = OnlineRoom.fromDynamic(roomCode, current);
        if (room.isFinished) return Transaction.abort();
        final updated = room.copyWith(
          status: OnlineRoomStatus.finished,
          winner: resigningSide.opponent,
          isDraw: false,
          endReason: OnlineEndReason.resigned,
          turnDeadlineMs: 0,
        );
        return Transaction.success(updated.toJson());
      });
    } catch (e) {
      throw OnlineMatchException(
        OnlineMatchErrorCode.networkError,
        e.toString(),
      );
    }
  }

  @override
  Future<void> claimTimeoutWin({
    required String roomCode,
    required PlayerSide winningSide,
  }) async {
    await ensureSignedIn();
    final ref = _roomRef(roomCode);
    try {
      await ref.runTransaction((current) {
        if (current == null) return Transaction.abort();
        final room = OnlineRoom.fromDynamic(roomCode, current);
        if (!room.isPlaying) return Transaction.abort();
        final updated = room.copyWith(
          status: OnlineRoomStatus.finished,
          winner: winningSide,
          isDraw: false,
          endReason: OnlineEndReason.timeout,
          turnDeadlineMs: 0,
        );
        return Transaction.success(updated.toJson());
      });
    } catch (_) {
      // Ignore concurrent timeout claims
    }
  }

  @override
  Future<void> leaveWaitingRoom(String roomCode) async {
    if (!isConfigured) return;
    await cancelQuickMatch();
    final uid = currentUid;
    if (uid == null) return;
    try {
      await _roomRef(roomCode).runTransaction((current) {
        if (current == null) return Transaction.abort();
        final room = OnlineRoom.fromDynamic(roomCode, current);
        if (room.isWaiting && room.lightPlayer?.uid == uid) {
          return Transaction.success(null);
        }
        return Transaction.abort();
      });
    } catch (_) {
      // Best-effort cleanup
    }
  }

  @override
  Future<void> setPresence({
    required String roomCode,
    required PlayerSide side,
    required bool online,
  }) async {
    if (!isConfigured) return;
    try {
      final playerRef = _db.ref('rooms/$roomCode/players/${side.name}');
      if (online) {
        await playerRef.onDisconnect().update({
          'online': false,
          'lastSeenMs': ServerValue.timestamp,
        });
      }
      await playerRef.update({
        'online': online,
        'lastSeenMs': ServerValue.timestamp,
      });
    } catch (_) {
      // Ignore transient presence errors
    }
  }

  @override
  void dispose() {}
}
