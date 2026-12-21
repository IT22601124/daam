import 'dart:async';

import 'package:daam/app/app.dart';
import 'package:daam/models/move.dart';
import 'package:daam/models/online_match.dart';
import 'package:daam/models/piece.dart';
import 'package:daam/providers/online_game_provider.dart';
import 'package:daam/providers/settings_provider.dart';
import 'package:daam/services/online_match_service.dart';
import 'package:daam/services/sound_service.dart';
import 'package:daam/services/storage_service.dart';
import 'package:daam/widgets/daam_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentSoundService implements SoundService {
  @override
  void configure({required bool soundEnabled, required bool hapticsEnabled}) {}
  @override
  Future<void> playSelect() async {}
  @override
  Future<void> playMove() async {}
  @override
  Future<void> playCapture() async {}
  @override
  Future<void> playKingPromotion() async {}
  @override
  Future<void> playWin() async {}
  @override
  Future<void> playLose() async {}
  @override
  Future<void> dispose() async {}
}

/// Shared in-memory hub simulating Firebase Realtime Database across 2 devices.
class _InMemoryOnlineHub {
  final Map<String, OnlineRoom> rooms = {};
  final Map<String, StreamController<OnlineRoom?>> controllers = {};
  String? waitingQuickMatchRoomCode;
  String? waitingQuickMatchUid;
  int _codeCounter = 100001;

  Stream<OnlineRoom?> watch(String roomCode) {
    final controller = controllers.putIfAbsent(
      roomCode,
      () => StreamController<OnlineRoom?>.broadcast(),
    );
    return controller.stream;
  }

  void emit(OnlineRoom room) {
    rooms[room.roomCode] = room;
    controllers[room.roomCode]?.add(room);
  }

  String nextCode() => '${_codeCounter++}';

  void dispose() {
    for (final c in controllers.values) {
      c.close();
    }
  }
}

class _FakeOnlineMatchService implements OnlineMatchService {
  _FakeOnlineMatchService({
    required this.hub,
    required this.uid,
  });

  final _InMemoryOnlineHub hub;
  final String uid;

  @override
  bool get isConfigured => true;

  @override
  String? get currentUid => uid;

  @override
  Future<String> ensureSignedIn() async => uid;

  @override
  Future<OnlineRoom> createRoom({
    required String playerName,
    required bool mandatoryCapture,
    int turnDurationSeconds = 60,
  }) async {
    final code = hub.nextCode();
    final room = OnlineRoom(
      roomCode: code,
      status: OnlineRoomStatus.waiting,
      mandatoryCapture: mandatoryCapture,
      turnDurationSeconds: turnDurationSeconds,
      lightPlayer: OnlinePlayerInfo(
        uid: uid,
        name: playerName,
        online: true,
        lastSeenMs: DateTime.now().millisecondsSinceEpoch,
      ),
      currentTurn: PlayerSide.light,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    hub.emit(room);
    return room;
  }

  @override
  Future<OnlineRoom> joinRoom({
    required String roomCode,
    required String playerName,
  }) async {
    final existing = hub.rooms[roomCode];
    if (existing == null) {
      throw const OnlineMatchException(OnlineMatchErrorCode.roomNotFound);
    }
    if (existing.sideForUid(uid) != null) return existing;
    if (existing.darkPlayer != null) {
      throw const OnlineMatchException(OnlineMatchErrorCode.roomFull);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = existing.copyWith(
      status: OnlineRoomStatus.playing,
      darkPlayer: OnlinePlayerInfo(
        uid: uid,
        name: playerName,
        online: true,
        lastSeenMs: now,
      ),
      turnDeadlineMs: now + existing.turnDurationSeconds * 1000,
    );
    hub.emit(updated);
    return updated;
  }

  @override
  Future<OnlineRoom?> fetchRoom(String roomCode) async => hub.rooms[roomCode];

  @override
  Future<OnlineRoom> findOrCreateQuickMatch({
    required String playerName,
    required bool mandatoryCapture,
    int turnDurationSeconds = 60,
  }) async {
    if (hub.waitingQuickMatchRoomCode != null &&
        hub.waitingQuickMatchUid != uid) {
      final code = hub.waitingQuickMatchRoomCode!;
      hub.waitingQuickMatchRoomCode = null;
      hub.waitingQuickMatchUid = null;
      return joinRoom(roomCode: code, playerName: playerName);
    }
    final created = await createRoom(
      playerName: playerName,
      mandatoryCapture: mandatoryCapture,
      turnDurationSeconds: turnDurationSeconds,
    );
    hub.waitingQuickMatchRoomCode = created.roomCode;
    hub.waitingQuickMatchUid = uid;
    return created;
  }

  @override
  Future<void> cancelQuickMatch() async {
    if (hub.waitingQuickMatchUid == uid) {
      hub.waitingQuickMatchRoomCode = null;
      hub.waitingQuickMatchUid = null;
    }
  }

  @override
  Stream<OnlineRoom?> watchRoom(String roomCode) => hub.watch(roomCode);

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
    final existing = hub.rooms[roomCode];
    if (existing == null ||
        existing.currentTurn != by ||
        existing.moves.length != moveIndex) {
      throw const OnlineMatchException(OnlineMatchErrorCode.notYourTurn);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = existing.copyWith(
      moves: [
        ...existing.moves,
        OnlineMoveRecord(index: moveIndex, by: by, move: move, timestampMs: now),
      ],
      currentTurn: nextTurn,
      turnDeadlineMs: isGameOver ? 0 : now + turnDurationSeconds * 1000,
      status: isGameOver ? OnlineRoomStatus.finished : OnlineRoomStatus.playing,
      winner: isGameOver ? winner : null,
      isDraw: isGameOver && isDraw,
      endReason: isGameOver ? endReason : OnlineEndReason.none,
    );
    hub.emit(updated);
  }

  @override
  Future<void> resignMatch({
    required String roomCode,
    required PlayerSide resigningSide,
  }) async {
    final existing = hub.rooms[roomCode];
    if (existing == null || existing.isFinished) return;
    hub.emit(
      existing.copyWith(
        status: OnlineRoomStatus.finished,
        winner: resigningSide.opponent,
        isDraw: false,
        endReason: OnlineEndReason.resigned,
        turnDeadlineMs: 0,
      ),
    );
  }

  @override
  Future<void> claimTimeoutWin({
    required String roomCode,
    required PlayerSide winningSide,
  }) async {
    final existing = hub.rooms[roomCode];
    if (existing == null || !existing.isPlaying) return;
    hub.emit(
      existing.copyWith(
        status: OnlineRoomStatus.finished,
        winner: winningSide,
        isDraw: false,
        endReason: OnlineEndReason.timeout,
        turnDeadlineMs: 0,
      ),
    );
  }

  @override
  Future<void> leaveWaitingRoom(String roomCode) async {
    final existing = hub.rooms[roomCode];
    if (existing != null && existing.isWaiting) {
      hub.rooms.remove(roomCode);
    }
    await cancelQuickMatch();
  }

  @override
  Future<void> setPresence({
    required String roomCode,
    required PlayerSide side,
    required bool online,
  }) async {
    final existing = hub.rooms[roomCode];
    if (existing == null) return;
    final updated = side == PlayerSide.light
        ? existing.copyWith(
            lightPlayer: existing.lightPlayer?.copyWith(online: online),
          )
        : existing.copyWith(
            darkPlayer: existing.darkPlayer?.copyWith(online: online),
          );
    hub.emit(updated);
  }

  @override
  void dispose() {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Online Multiplayer Synchronization Tests', () {
    test('Two devices create/join room, flip board for P2, sync moves & resign',
        () async {
      final hub = _InMemoryOnlineHub();
      addTearDown(hub.dispose);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();
      final settings = SettingsProvider(storage: storage, soundService: sound);

      final p1 = OnlineGameProvider(
        settings: settings,
        soundService: sound,
        service: _FakeOnlineMatchService(hub: hub, uid: 'uid_p1'),
      );
      final p2 = OnlineGameProvider(
        settings: settings,
        soundService: sound,
        service: _FakeOnlineMatchService(hub: hub, uid: 'uid_p2'),
      );
      addTearDown(() {
        p1.dispose();
        p2.dispose();
      });

      // 1. Player 1 creates room
      final created = await p1.createRoom(playerName: 'Kasun');
      expect(created, isTrue);
      expect(p1.isWaitingForOpponent, isTrue);
      expect(p1.mySide, PlayerSide.light);
      expect(p1.shouldFlipBoard, isFalse);

      final roomCode = p1.room!.roomCode;

      // 2. Player 2 joins using 6-digit code
      final joined = await p2.joinRoom(roomCode: roomCode, playerName: 'Nimal');
      expect(joined, isTrue);
      await Future<void>.delayed(Duration.zero);

      expect(p1.isMatchActive, isTrue);
      expect(p2.isMatchActive, isTrue);
      expect(p2.mySide, PlayerSide.dark);
      expect(p2.shouldFlipBoard, isTrue);

      // 3. Player 1 makes a legal opening move: (7,1) -> (6,0)
      expect(p1.isMyTurn, isTrue);
      expect(p2.isMyTurn, isFalse);

      await p1.handleSquareTap(const BoardPosition(7, 1));
      await p1.handleSquareTap(const BoardPosition(6, 0));
      await Future<void>.delayed(Duration.zero);

      expect(p1.state.moveHistory.length, 1);
      expect(p2.state.moveHistory.length, 1);
      expect(p2.state.board.pieceAt(6, 0)?.side, PlayerSide.light);
      expect(p2.isMyTurn, isTrue);
      expect(p1.isMyTurn, isFalse);

      // 4. Player 2 makes a legal Dark response: (4,0) -> (5,1)
      await p2.handleSquareTap(const BoardPosition(4, 0));
      await p2.handleSquareTap(const BoardPosition(5, 1));
      await Future<void>.delayed(Duration.zero);

      expect(p1.state.moveHistory.length, 2);
      expect(p2.state.moveHistory.length, 2);
      expect(p1.state.board.pieceAt(5, 1)?.side, PlayerSide.dark);
      expect(p1.isMyTurn, isTrue);

      // 5. Player 2 resigns -> Player 1 declared winner
      await p2.resignMatch();
      await Future<void>.delayed(Duration.zero);

      expect(p1.isMatchFinished, isTrue);
      expect(p1.resolvedWinner, PlayerSide.light);
      expect(p1.resolvedEndReason, OnlineEndReason.resigned);
    });

    test('Quick Match automatically pairs two players into the same room',
        () async {
      final hub = _InMemoryOnlineHub();
      addTearDown(hub.dispose);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();
      final settings = SettingsProvider(storage: storage, soundService: sound);

      final p1 = OnlineGameProvider(
        settings: settings,
        soundService: sound,
        service: _FakeOnlineMatchService(hub: hub, uid: 'qm_1'),
      );
      final p2 = OnlineGameProvider(
        settings: settings,
        soundService: sound,
        service: _FakeOnlineMatchService(hub: hub, uid: 'qm_2'),
      );
      addTearDown(() {
        p1.dispose();
        p2.dispose();
      });

      await p1.startQuickMatch(playerName: 'Alice');
      expect(p1.isWaitingForOpponent, isTrue);

      await p2.startQuickMatch(playerName: 'Bob');
      await Future<void>.delayed(Duration.zero);

      expect(p1.room?.roomCode, p2.room?.roomCode);
      expect(p1.isMatchActive, isTrue);
      expect(p2.isMatchActive, isTrue);
    });

    testWidgets(
        'Online Lobby & Online Game screens render cleanly and support flipped board',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final hub = _InMemoryOnlineHub();
      addTearDown(hub.dispose);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();

      // Pre-create a waiting room from Player 1 so the UI device joins as Player 2 (flipped!)
      final hostService = _FakeOnlineMatchService(hub: hub, uid: 'host_uid');
      final hostedRoom = await hostService.createRoom(
        playerName: 'Host',
        mandatoryCapture: false,
      );

      final joinerService =
          _FakeOnlineMatchService(hub: hub, uid: 'joiner_uid');

      await tester.pumpWidget(
        DaamApp(
          storageService: storage,
          soundService: sound,
          onlineMatchService: joinerService,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Open Online Multiplayer from Main Menu
      expect(find.text('Online Multiplayer'), findsOneWidget);
      await tester.tap(find.text('Online Multiplayer'));
      await tester.pumpAndSettle();

      expect(find.text('Quick Match'), findsOneWidget);
      expect(find.text('Create Room'), findsAtLeastNWidgets(1));
      expect(find.text('Join Room'), findsOneWidget);

      // Join hosted room as Player 2
      final codeField = find.widgetWithText(TextField, '6-digit room code');
      await tester.ensureVisible(codeField);
      await tester.enterText(codeField, hostedRoom.roomCode);
      await tester.tap(find.text('Join'));
      await tester.pumpAndSettle();

      // Online Game Screen should now be open with flipped board for Player 2
      expect(find.text('ROOM #${hostedRoom.roomCode}'), findsOneWidget);
      expect(find.text('Host'), findsOneWidget);
      expect(find.text('Resign'), findsOneWidget);

      final boardWidget = tester.widget<DaamBoard>(find.byType(DaamBoard));
      expect(boardWidget.flipBoard, isTrue);
    });
  });
}
