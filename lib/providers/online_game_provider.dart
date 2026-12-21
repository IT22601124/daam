import 'dart:async';
import 'package:flutter/foundation.dart';

import '../engine/game_engine.dart';
import '../models/game_rules.dart';
import '../models/game_state.dart';
import '../models/move.dart';
import '../models/online_match.dart';
import '../models/piece.dart';
import '../services/online_match_service.dart';
import '../services/sound_service.dart';
import 'game_provider.dart';
import 'settings_provider.dart';

enum _OnlineNoticeType {
  mandatoryCapture,
  blockedPiece,
}

/// Real-time state controller for an online 2-player Daam match over Firebase.
///
/// Mirrors [GameProvider] for local selection, forced-capture hints, smooth
/// hop animations, and audio cues while keeping both devices synchronized via
/// deterministic [GameEngine] move replay.
class OnlineGameProvider extends ChangeNotifier {
  OnlineGameProvider({
    required this._settings,
    required this._soundService,
    required this._service,
  }) : _engine = GameEngine(rules: const GameRulesConfig.classicSriLankan()) {
    _state = _engine.createInitialState();
  }

  final SettingsProvider _settings;
  final SoundService _soundService;
  final OnlineMatchService _service;

  GameEngine _engine;
  late GameState _state;

  OnlineRoom? _room;
  PlayerSide? _mySide;
  String? _myUid;

  bool _isBusy = false;
  bool _isSearchingQuickMatch = false;
  bool _isSubmittingMove = false;
  bool _isAnimating = false;
  bool _hasTriggeredGameOver = false;
  bool _hasClaimedTimeout = false;

  OnlineMatchErrorCode? _errorCode;
  String? _errorDetails;

  StreamSubscription<OnlineRoom?>? _roomSub;
  Timer? _clockTimer;
  int _remainingTurnSeconds = 60;
  int _appliedMoveCount = 0;
  int _sessionToken = 0;

  // Selection & legal move state
  BoardPosition? _selectedPosition;
  List<Move> _selectedMoves = const [];
  List<Move> _allLegalMoves = const [];
  Set<BoardPosition> _forcedCaptureOrigins = const {};
  int _mandatoryCaptureMaxCount = 0;
  _OnlineNoticeType? _statusNoticeType;

  // Active move animation state exposed to DaamBoard
  Move? _animatingMove;
  Piece? _animatingPiece;
  Map<BoardPosition, Piece> _pendingCapturedPieces = const {};

  MoveAnimationCallback? onAnimateMove;
  VoidCallback? onGameEnded;
  VoidCallback? onMatchStarted;

  // --- Public Getters ---

  bool get isFirebaseConfigured => _service.isConfigured;
  OnlineRoom? get room => _room;
  GameState get state => _state;
  PlayerSide? get mySide => _mySide;
  String? get myUid => _myUid;

  /// Flip board 180° for Player 2 (Dark) so both players always play upward.
  bool get shouldFlipBoard => _mySide == PlayerSide.dark;

  bool get isBusy => _isBusy;
  bool get isSearchingQuickMatch => _isSearchingQuickMatch;
  bool get isSubmittingMove => _isSubmittingMove;
  bool get isAnimating => _isAnimating;

  OnlineMatchErrorCode? get errorCode => _errorCode;
  String? get errorDetails => _errorDetails;

  int get remainingTurnSeconds => _remainingTurnSeconds;

  bool get isWaitingForOpponent => _room != null && _room!.isWaiting;
  bool get isMatchActive => _room != null && _room!.isPlaying;
  bool get isMatchFinished =>
      (_room != null && _room!.isFinished) || _state.isGameOver;

  bool get isMyTurn =>
      isMatchActive &&
      !isMatchFinished &&
      _mySide != null &&
      _state.currentTurn == _mySide &&
      !_isSubmittingMove &&
      !_isAnimating;

  OnlinePlayerInfo? get myPlayerInfo =>
      _mySide != null ? _room?.playerFor(_mySide!) : null;
  OnlinePlayerInfo? get opponentPlayerInfo =>
      _mySide != null ? _room?.playerFor(_mySide!.opponent) : null;

  bool get isOpponentOnline => opponentPlayerInfo?.online ?? false;

  BoardPosition? get selectedPosition => _selectedPosition;
  List<Move> get selectedMoves => _selectedMoves;
  Set<BoardPosition> get forcedCaptureOrigins => _forcedCaptureOrigins;
  bool get hasMandatoryCapture => _forcedCaptureOrigins.isNotEmpty;
  int get mandatoryCaptureMaxCount => _mandatoryCaptureMaxCount;

  String? get statusNotice {
    switch (_statusNoticeType) {
      case null:
        return null;
      case _OnlineNoticeType.mandatoryCapture:
        return _settings.strings
            .mandatoryCaptureNotice(_mandatoryCaptureMaxCount);
      case _OnlineNoticeType.blockedPiece:
        return _settings.strings.blockedPieceNotice;
    }
  }

  Move? get animatingMove => _animatingMove;
  Piece? get animatingPiece => _animatingPiece;
  Map<BoardPosition, Piece> get pendingCapturedPieces => _pendingCapturedPieces;

  Set<BoardPosition> get validDestinations =>
      _selectedMoves.map((m) => m.to).toSet();

  Set<BoardPosition> get captureDestinations =>
      _selectedMoves.where((m) => m.isCapture).map((m) => m.to).toSet();

  List<List<BoardPosition>> get previewPaths => _selectedMoves
      .where((m) => m.isCapture)
      .map((m) => m.path)
      .toList(growable: false);

  PlayerSide? get resolvedWinner {
    if (_room != null && _room!.isFinished) {
      return _room!.winner;
    }
    return _state.winner;
  }

  bool get resolvedIsDraw {
    if (_room != null && _room!.isFinished) {
      return _room!.isDraw;
    }
    return _state.status == GameStatus.draw;
  }

  OnlineEndReason get resolvedEndReason {
    if (_room != null && _room!.endReason != OnlineEndReason.none) {
      return _room!.endReason;
    }
    return OnlineEndReasonX.fromGameEndReason(_state.endReason);
  }

  void clearError() {
    if (_errorCode != null || _errorDetails != null) {
      _errorCode = null;
      _errorDetails = null;
      notifyListeners();
    }
  }

  // --- Room Lifecycle ---

  Future<bool> createRoom({required String playerName}) async {
    return _runLobbyAction(() async {
      await _settings.setPlayerName(playerName);
      final uid = await _service.ensureSignedIn();
      _myUid = uid;
      final created = await _service.createRoom(
        playerName: playerName,
        mandatoryCapture: _settings.mandatoryCapture,
      );
      await _attachToRoom(created, uid);
      return true;
    });
  }

  Future<bool> joinRoom({
    required String roomCode,
    required String playerName,
  }) async {
    return _runLobbyAction(() async {
      await _settings.setPlayerName(playerName);
      final uid = await _service.ensureSignedIn();
      _myUid = uid;
      final joined = await _service.joinRoom(
        roomCode: roomCode,
        playerName: playerName,
      );
      await _attachToRoom(joined, uid);
      return true;
    });
  }

  Future<bool> startQuickMatch({required String playerName}) async {
    return _runLobbyAction(() async {
      await _settings.setPlayerName(playerName);
      _isSearchingQuickMatch = true;
      notifyListeners();
      final uid = await _service.ensureSignedIn();
      _myUid = uid;
      final matched = await _service.findOrCreateQuickMatch(
        playerName: playerName,
        mandatoryCapture: _settings.mandatoryCapture,
      );
      await _attachToRoom(matched, uid);
      if (matched.isPlaying) {
        _isSearchingQuickMatch = false;
      }
      return true;
    });
  }

  Future<bool> rejoinSavedRoom() async {
    final savedCode = _settings.activeOnlineRoom;
    if (savedCode == null || savedCode.isEmpty) return false;
    return _runLobbyAction(() async {
      final uid = await _service.ensureSignedIn();
      _myUid = uid;
      final existing = await _service.fetchRoom(savedCode);
      if (existing == null || existing.isFinished || existing.sideForUid(uid) == null) {
        await _settings.setActiveOnlineRoom(null);
        throw const OnlineMatchException(OnlineMatchErrorCode.roomNotFound);
      }
      await _service.setPresence(
        roomCode: existing.roomCode,
        side: existing.sideForUid(uid)!,
        online: true,
      );
      await _attachToRoom(existing, uid);
      return true;
    });
  }

  Future<void> cancelWaitingOrQuickMatch() async {
    final code = _room?.roomCode;
    final wasWaiting = _room?.isWaiting ?? false;
    _isSearchingQuickMatch = false;
    await _detachRoom(clearSavedRoom: true);
    if (wasWaiting && code != null) {
      await _service.leaveWaitingRoom(code);
    } else {
      await _service.cancelQuickMatch();
    }
    notifyListeners();
  }

  Future<void> leaveMatch() async {
    final currentRoom = _room;
    final side = _mySide;
    await _detachRoom(clearSavedRoom: currentRoom?.isFinished ?? true);
    if (currentRoom != null && side != null) {
      if (currentRoom.isWaiting) {
        await _service.leaveWaitingRoom(currentRoom.roomCode);
      } else if (currentRoom.isPlaying) {
        await _service.setPresence(
          roomCode: currentRoom.roomCode,
          side: side,
          online: false,
        );
      }
    }
    notifyListeners();
  }

  Future<void> resignMatch() async {
    final currentRoom = _room;
    final side = _mySide;
    if (currentRoom == null || side == null || currentRoom.isFinished) return;
    try {
      await _service.resignMatch(
        roomCode: currentRoom.roomCode,
        resigningSide: side,
      );
      await _settings.setActiveOnlineRoom(null);
    } on OnlineMatchException catch (e) {
      _errorCode = e.code;
      _errorDetails = e.details;
      notifyListeners();
    }
  }

  // --- Gameplay Interaction ---

  Future<void> handleSquareTap(BoardPosition pos) async {
    if (!isMyTurn || _mySide == null || _room == null) return;

    // 1. Tap on valid destination (or intermediate hop) -> submit move!
    if (_selectedPosition != null) {
      final matchingByEnd =
          _selectedMoves.where((m) => m.to == pos).toList()
            ..sort((a, b) => b.captureCount.compareTo(a.captureCount));
      if (matchingByEnd.isNotEmpty) {
        await _commitLocalMove(matchingByEnd.first);
        return;
      }

      if (pos != _selectedPosition) {
        final matchingByHop = _selectedMoves
            .where((m) => m.path.length > 2 && m.path.contains(pos))
            .toList(growable: false);
        if (matchingByHop.isNotEmpty) {
          await _commitLocalMove(matchingByHop.first);
          return;
        }
      }
    }

    // 2. Tap on one of my own pieces
    final piece = _state.board.pieceAtPos(pos);
    if (piece != null && piece.side == _mySide) {
      if (_selectedPosition == pos) {
        _selectedPosition = null;
        _selectedMoves = const [];
        _statusNoticeType = null;
        notifyListeners();
        return;
      }

      final movesFromPos =
          _allLegalMoves.where((m) => m.from == pos).toList(growable: false);
      if (movesFromPos.isNotEmpty) {
        _selectedPosition = pos;
        _selectedMoves = movesFromPos;
        _statusNoticeType = null;
        unawaited(_soundService.playSelect());
        notifyListeners();
        return;
      }

      if (hasMandatoryCapture) {
        _statusNoticeType = _OnlineNoticeType.mandatoryCapture;
        if (_forcedCaptureOrigins.length == 1) {
          final forcedPos = _forcedCaptureOrigins.first;
          _selectedPosition = forcedPos;
          _selectedMoves = _allLegalMoves
              .where((m) => m.from == forcedPos)
              .toList(growable: false);
        } else {
          _selectedPosition = null;
          _selectedMoves = const [];
        }
        unawaited(_soundService.playSelect());
        notifyListeners();
        return;
      } else {
        _statusNoticeType = _OnlineNoticeType.blockedPiece;
        _selectedPosition = null;
        _selectedMoves = const [];
        notifyListeners();
        return;
      }
    }

    // 3. Clear selection
    if (_selectedPosition != null || _statusNoticeType != null) {
      _selectedPosition = null;
      _selectedMoves = const [];
      _statusNoticeType = null;
      notifyListeners();
    }
  }

  Future<void> _commitLocalMove(Move move) async {
    final currentRoom = _room;
    final side = _mySide;
    if (currentRoom == null || side == null || _isSubmittingMove) return;

    final token = _sessionToken;
    final previousState = _state;
    final moveIndex = _appliedMoveCount;
    final nextState = _engine.applyMove(previousState, move);

    _isSubmittingMove = true;
    _selectedPosition = null;
    _selectedMoves = const [];
    _statusNoticeType = null;
    notifyListeners();

    try {
      await _service.submitMove(
        roomCode: currentRoom.roomCode,
        by: side,
        move: move,
        moveIndex: moveIndex,
        nextTurn: nextState.currentTurn,
        turnDurationSeconds: currentRoom.turnDurationSeconds,
        isGameOver: nextState.isGameOver,
        winner: nextState.winner,
        isDraw: nextState.status == GameStatus.draw,
        endReason: OnlineEndReasonX.fromGameEndReason(nextState.endReason),
      );
      if (token != _sessionToken) return;
      if (_appliedMoveCount <= moveIndex) {
        await _applyAndAnimateMove(move, previousState: previousState);
      }
    } on OnlineMatchException catch (e) {
      _errorCode = e.code;
      _errorDetails = e.details;
    } finally {
      if (token == _sessionToken) {
        _isSubmittingMove = false;
        notifyListeners();
      }
    }
  }

  // --- Internal Room Sync & Animation ---

  Future<bool> _runLobbyAction(Future<bool> Function() action) async {
    _errorCode = null;
    _errorDetails = null;
    _isBusy = true;
    notifyListeners();
    try {
      return await action();
    } on OnlineMatchException catch (e) {
      _errorCode = e.code;
      _errorDetails = e.details;
      _isSearchingQuickMatch = false;
      return false;
    } catch (e) {
      _errorCode = OnlineMatchErrorCode.networkError;
      _errorDetails = e.toString();
      _isSearchingQuickMatch = false;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _attachToRoom(OnlineRoom initialRoom, String uid) async {
    await _detachRoom(clearSavedRoom: false);
    _sessionToken++;

    _room = initialRoom;
    _myUid = uid;
    _mySide = initialRoom.sideForUid(uid);
    _hasTriggeredGameOver = false;
    _hasClaimedTimeout = false;

    final rules = GameRulesConfig(
      mandatoryCapture: initialRoom.mandatoryCapture,
      majorityCapture: initialRoom.mandatoryCapture,
    );
    _engine = GameEngine(rules: rules);
    _state = _engine.createInitialState();
    _appliedMoveCount = 0;

    // Deterministically replay any moves already present (e.g. on reconnect)
    for (final record in initialRoom.moves) {
      _state = _engine.applyMove(_state, record.move);
      _appliedMoveCount++;
    }
    _refreshTurnDerivedData();
    _syncClock(initialRoom);

    if (!initialRoom.isFinished) {
      await _settings.setActiveOnlineRoom(initialRoom.roomCode);
    }

    final token = _sessionToken;
    _roomSub = _service.watchRoom(initialRoom.roomCode).listen(
      (updatedRoom) {
        if (token != _sessionToken || updatedRoom == null) return;
        unawaited(_handleRoomSnapshot(updatedRoom, token));
      },
      onError: (Object err) {
        if (token != _sessionToken) return;
        _errorCode = OnlineMatchErrorCode.networkError;
        _errorDetails = err.toString();
        notifyListeners();
      },
    );

    _startClockTicker();
    notifyListeners();
  }

  Future<void> _handleRoomSnapshot(OnlineRoom updatedRoom, int token) async {
    final wasWaiting = _room?.isWaiting ?? false;
    _room = updatedRoom;
    _mySide ??= updatedRoom.sideForUid(_myUid);

    if (wasWaiting && updatedRoom.isPlaying) {
      _isSearchingQuickMatch = false;
      _syncClock(updatedRoom);
      notifyListeners();
      onMatchStarted?.call();
    }

    // Apply any new remote moves sequentially with hop animation!
    if (updatedRoom.moves.length > _appliedMoveCount) {
      for (int i = _appliedMoveCount; i < updatedRoom.moves.length; i++) {
        if (token != _sessionToken) return;
        final record = updatedRoom.moves[i];
        await _applyAndAnimateMove(record.move, previousState: _state);
      }
    }

    if (token != _sessionToken) return;

    _syncClock(updatedRoom);
    _refreshTurnDerivedData();
    notifyListeners();

    if (updatedRoom.isFinished) {
      await _handleMatchFinished();
    }
  }

  Future<void> _applyAndAnimateMove(
    Move move, {
    required GameState previousState,
  }) async {
    final token = _sessionToken;
    final movingPiece = previousState.board.pieceAtPos(move.from);
    if (movingPiece == null) {
      // Already applied locally
      return;
    }

    final Map<BoardPosition, Piece> capturedSnapshot = {};
    for (final capPos in move.capturedPositions) {
      final capPiece = previousState.board.pieceAtPos(capPos);
      if (capPiece != null) {
        capturedSnapshot[capPos] = capPiece;
      }
    }

    final nextState = _engine.applyMove(previousState, move);

    _selectedPosition = null;
    _selectedMoves = const [];
    _statusNoticeType = null;
    _state = nextState;
    _appliedMoveCount++;
    _isAnimating = true;
    _animatingMove = move;
    _animatingPiece = movingPiece;
    _pendingCapturedPieces = capturedSnapshot;
    notifyListeners();

    if (move.promotesToKing) {
      unawaited(_soundService.playKingPromotion());
    } else if (move.isCapture) {
      unawaited(_soundService.playCapture());
    } else {
      unawaited(_soundService.playMove());
    }

    if (onAnimateMove != null) {
      await onAnimateMove!(move);
    }

    if (token != _sessionToken) return;

    _isAnimating = false;
    _animatingMove = null;
    _animatingPiece = null;
    _pendingCapturedPieces = const {};
    _refreshTurnDerivedData();
    notifyListeners();
  }

  Future<void> _handleMatchFinished() async {
    if (_hasTriggeredGameOver) return;
    _hasTriggeredGameOver = true;
    _clockTimer?.cancel();
    await _settings.setActiveOnlineRoom(null);

    final winner = resolvedWinner;
    final isDraw = resolvedIsDraw;
    if (!isDraw && _mySide != null) {
      if (winner == _mySide) {
        unawaited(_soundService.playWin());
      } else {
        unawaited(_soundService.playLose());
      }
    }

    onGameEnded?.call();
  }

  void _syncClock(OnlineRoom room) {
    if (!room.isPlaying || room.turnDeadlineMs <= 0) {
      _remainingTurnSeconds = room.turnDurationSeconds;
      _hasClaimedTimeout = false;
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final diffSec = ((room.turnDeadlineMs - nowMs) / 1000).ceil();
    _remainingTurnSeconds = diffSec.clamp(0, room.turnDurationSeconds);
    if (_remainingTurnSeconds > 0) {
      _hasClaimedTimeout = false;
    }
  }

  void _startClockTicker() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final currentRoom = _room;
      if (currentRoom == null || !currentRoom.isPlaying) return;
      if (currentRoom.turnDeadlineMs <= 0) return;

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final remaining = ((currentRoom.turnDeadlineMs - nowMs) / 1000)
          .ceil()
          .clamp(0, currentRoom.turnDurationSeconds);
      if (remaining != _remainingTurnSeconds) {
        _remainingTurnSeconds = remaining;
        notifyListeners();
      }

      // If opponent's turn clock hits 0, claim timeout victory once.
      if (remaining == 0 &&
          !_hasClaimedTimeout &&
          _mySide != null &&
          currentRoom.currentTurn != _mySide) {
        _hasClaimedTimeout = true;
        unawaited(
          _service.claimTimeoutWin(
            roomCode: currentRoom.roomCode,
            winningSide: _mySide!,
          ),
        );
      }
    });
  }

  void _refreshTurnDerivedData() {
    if (isMatchFinished || !isMatchActive || _mySide == null) {
      _allLegalMoves = const [];
      _forcedCaptureOrigins = const {};
      _mandatoryCaptureMaxCount = 0;
      return;
    }

    if (_state.currentTurn != _mySide) {
      _allLegalMoves = const [];
      _forcedCaptureOrigins = const {};
      _mandatoryCaptureMaxCount = 0;
      return;
    }

    _allLegalMoves = _engine.getLegalMoves(_state);
    if (_state.rules.mandatoryCapture &&
        _allLegalMoves.isNotEmpty &&
        _allLegalMoves.first.isCapture) {
      _forcedCaptureOrigins = _allLegalMoves.map((m) => m.from).toSet();
      _mandatoryCaptureMaxCount = _allLegalMoves.first.captureCount;
    } else {
      _forcedCaptureOrigins = const {};
      _mandatoryCaptureMaxCount = 0;
    }
  }

  Future<void> _detachRoom({required bool clearSavedRoom}) async {
    _sessionToken++;
    _clockTimer?.cancel();
    _clockTimer = null;
    await _roomSub?.cancel();
    _roomSub = null;

    _room = null;
    _mySide = null;
    _isSubmittingMove = false;
    _isAnimating = false;
    _hasTriggeredGameOver = false;
    _hasClaimedTimeout = false;
    _selectedPosition = null;
    _selectedMoves = const [];
    _allLegalMoves = const [];
    _forcedCaptureOrigins = const {};
    _mandatoryCaptureMaxCount = 0;
    _statusNoticeType = null;
    _animatingMove = null;
    _animatingPiece = null;
    _pendingCapturedPieces = const {};
    _appliedMoveCount = 0;

    if (clearSavedRoom) {
      await _settings.setActiveOnlineRoom(null);
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _roomSub?.cancel();
    _service.dispose();
    super.dispose();
  }
}
