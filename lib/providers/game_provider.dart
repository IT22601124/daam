import 'dart:async';
import 'package:flutter/foundation.dart';

import '../ai/ai_player.dart';
import '../engine/game_engine.dart';
import '../models/difficulty.dart';
import '../models/game_rules.dart';
import '../models/game_state.dart';
import '../models/move.dart';
import '../models/piece.dart';
import '../services/sound_service.dart';
import '../utils/game_constants.dart';
import 'settings_provider.dart';

/// Callback triggered when a move starts animating on the board UI.
typedef MoveAnimationCallback = Future<void> Function(Move move);

/// Types of transient gameplay notices shown above the board.
enum _StatusNoticeType {
  mandatoryCapture,
  blockedPiece,
}

/// Central state controller for an active offline Player-vs-AI Daam match.
///
/// Coordinates touch selection, legal-move highlights, hop-by-hop animations,
/// undo snapshots, audio feedback, non-blocking AI turns, and score recording.
class GameProvider extends ChangeNotifier {
  GameProvider({
    required this._settings,
    required this._soundService,
    GameEngine? engine,
    AiPlayer? aiPlayer,
  })  : _engine = engine ??
            GameEngine(
              rules: GameRulesConfig(
                mandatoryCapture: _settings.mandatoryCapture,
                majorityCapture: _settings.mandatoryCapture,
              ),
            ),
        _aiPlayer = aiPlayer ?? const AiPlayer() {
    _state = _engine.createInitialState();
    _refreshTurnDerivedData();
  }

  final SettingsProvider _settings;
  final SoundService _soundService;
  GameEngine _engine;
  final AiPlayer _aiPlayer;

  late GameState _state;
  AiDifficulty _difficulty = AiDifficulty.medium;
  final List<GameState> _undoStack = [];

  BoardPosition? _selectedPosition;
  List<Move> _selectedMoves = const [];
  List<Move> _allLegalMoves = const [];
  Set<BoardPosition> _forcedCaptureOrigins = const {};
  int _mandatoryCaptureMaxCount = 0;
  _StatusNoticeType? _statusNoticeType;

  bool _isAiThinking = false;
  bool _isAnimating = false;
  bool _hasRecordedResult = false;
  int _sessionToken = 0;

  // Active move animation state exposed to DaamBoard
  Move? _animatingMove;
  Piece? _animatingPiece;
  Map<BoardPosition, Piece> _pendingCapturedPieces = const {};

  /// Optional animation hook attached by [GameScreen].
  MoveAnimationCallback? onAnimateMove;

  /// Optional callback invoked once when the game reaches a terminal state.
  VoidCallback? onGameEnded;

  // --- Public Getters ---

  GameState get state => _state;
  AiDifficulty get difficulty => _difficulty;
  GameRulesConfig get rules => _state.rules;

  BoardPosition? get selectedPosition => _selectedPosition;
  List<Move> get selectedMoves => _selectedMoves;
  Set<BoardPosition> get forcedCaptureOrigins => _forcedCaptureOrigins;
  bool get hasMandatoryCapture => _forcedCaptureOrigins.isNotEmpty;
  int get mandatoryCaptureMaxCount => _mandatoryCaptureMaxCount;
  String? get statusNotice {
    switch (_statusNoticeType) {
      case null:
        return null;
      case _StatusNoticeType.mandatoryCapture:
        return _settings.strings
            .mandatoryCaptureNotice(_mandatoryCaptureMaxCount);
      case _StatusNoticeType.blockedPiece:
        return _settings.strings.blockedPieceNotice;
    }
  }

  bool get isAiThinking => _isAiThinking;
  bool get isAnimating => _isAnimating;
  bool get isHumanTurn =>
      !_state.isGameOver &&
      _state.currentTurn == PlayerSide.light &&
      !_isAiThinking &&
      !_isAnimating;

  bool get canUndo => _undoStack.isNotEmpty && !_isAnimating;

  Move? get animatingMove => _animatingMove;
  Piece? get animatingPiece => _animatingPiece;
  Map<BoardPosition, Piece> get pendingCapturedPieces => _pendingCapturedPieces;

  /// Destination squares selectable for the currently highlighted piece.
  Set<BoardPosition> get validDestinations =>
      _selectedMoves.map((m) => m.to).toSet();

  Set<BoardPosition> get captureDestinations =>
      _selectedMoves.where((m) => m.isCapture).map((m) => m.to).toSet();

  List<List<BoardPosition>> get previewPaths => _selectedMoves
      .where((m) => m.isCapture)
      .map((m) => m.path)
      .toList(growable: false);

  /// Starts a fresh match at [difficulty] using the active rule settings.
  void startNewGame(AiDifficulty difficulty) {
    _sessionToken++;
    _difficulty = difficulty;
    final configuredRules = GameRulesConfig(
      mandatoryCapture: _settings.mandatoryCapture,
      majorityCapture: _settings.mandatoryCapture,
    );
    _engine = GameEngine(rules: configuredRules);
    _state = _engine.createInitialState();
    _undoStack.clear();
    _selectedPosition = null;
    _selectedMoves = const [];
    _statusNoticeType = null;
    _isAiThinking = false;
    _isAnimating = false;
    _hasRecordedResult = false;
    _animatingMove = null;
    _animatingPiece = null;
    _pendingCapturedPieces = const {};
    _refreshTurnDerivedData();
    notifyListeners();
  }

  /// Restarts the current match at the same difficulty.
  void restartGame() => startNewGame(_difficulty);

  /// Handles a tap on square [pos] by the human player.
  Future<void> handleSquareTap(BoardPosition pos) async {
    if (!isHumanTurn) return;

    // 1. If tapping a valid destination (or unique intermediate hop) for the selected piece, execute move!
    if (_selectedPosition != null) {
      final matchingByEnd =
          _selectedMoves.where((m) => m.to == pos).toList()
            ..sort((a, b) => b.captureCount.compareTo(a.captureCount));
      if (matchingByEnd.isNotEmpty) {
        await _executeMove(matchingByEnd.first, saveUndoSnapshot: true);
        return;
      }

      // Also allow tapping an intermediate hop square of a multi-jump chain
      if (pos != _selectedPosition) {
        final matchingByHop = _selectedMoves
            .where((m) => m.path.length > 2 && m.path.contains(pos))
            .toList(growable: false);
        if (matchingByHop.isNotEmpty) {
          await _executeMove(matchingByHop.first, saveUndoSnapshot: true);
          return;
        }
      }
    }

    // 2. Otherwise check if the user tapped one of their own movable pieces.
    final piece = _state.board.pieceAtPos(pos);
    if (piece != null && piece.side == PlayerSide.light) {
      if (_selectedPosition == pos) {
        // Deselect on second tap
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

      // Piece cannot legally move right now — explain clearly why!
      if (hasMandatoryCapture) {
        _statusNoticeType = _StatusNoticeType.mandatoryCapture;
        // If only one piece can capture, auto-select it so its jump path lights up!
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
        _statusNoticeType = _StatusNoticeType.blockedPiece;
        _selectedPosition = null;
        _selectedMoves = const [];
        notifyListeners();
        return;
      }
    }

    // 3. Tapped an empty/unmovable square: clear selection.
    if (_selectedPosition != null || _statusNoticeType != null) {
      _selectedPosition = null;
      _selectedMoves = const [];
      _statusNoticeType = null;
      notifyListeners();
    }
  }

  /// Undoes back to the human player's most recent decision point.
  void undoLastTurn() {
    if (!canUndo) return;

    // Invalidate any in-flight AI search
    _sessionToken++;
    _isAiThinking = false;

    final previousHumanState = _undoStack.removeLast();
    _state = previousHumanState;
    _selectedPosition = null;
    _selectedMoves = const [];
    _statusNoticeType = null;
    _hasRecordedResult = false;
    _animatingMove = null;
    _animatingPiece = null;
    _pendingCapturedPieces = const {};
    _refreshTurnDerivedData();
    unawaited(_soundService.playSelect());
    notifyListeners();
  }

  Future<void> _executeMove(
    Move move, {
    required bool saveUndoSnapshot,
  }) async {
    final token = _sessionToken;
    final previousState = _state;
    final movingPiece = previousState.board.pieceAtPos(move.from);
    if (movingPiece == null) return;

    if (saveUndoSnapshot) {
      _undoStack.add(previousState);
    }

    // Capture pieces that will be removed after animation finishes (delayed removal!)
    final Map<BoardPosition, Piece> capturedSnapshot = {};
    for (final capPos in move.capturedPositions) {
      final capPiece = previousState.board.pieceAtPos(capPos);
      if (capPiece != null) {
        capturedSnapshot[capPos] = capPiece;
      }
    }

    // Apply move to authoritative engine
    final nextState = _engine.applyMove(previousState, move);

    _selectedPosition = null;
    _selectedMoves = const [];
    _statusNoticeType = null;
    _state = nextState;
    _isAnimating = true;
    _animatingMove = move;
    _animatingPiece = movingPiece;
    _pendingCapturedPieces = capturedSnapshot;
    notifyListeners();

    // Play tactile audio cue matching the move type
    if (move.promotesToKing) {
      unawaited(_soundService.playKingPromotion());
    } else if (move.isCapture) {
      unawaited(_soundService.playCapture());
    } else {
      unawaited(_soundService.playMove());
    }

    // Run smooth hop animation if GameScreen attached an AnimationController
    if (onAnimateMove != null) {
      await onAnimateMove!(move);
    }

    // Guard against restart/undo occurring mid-animation
    if (token != _sessionToken) return;

    _isAnimating = false;
    _animatingMove = null;
    _animatingPiece = null;
    _pendingCapturedPieces = const {};
    _refreshTurnDerivedData();
    notifyListeners();

    if (_state.isGameOver) {
      await _handleGameOver();
      return;
    }

    if (_state.currentTurn == PlayerSide.dark) {
      unawaited(_runAiTurn(token));
    }
  }

  Future<void> _runAiTurn(int token) async {
    if (token != _sessionToken || _state.isGameOver) return;

    _isAiThinking = true;
    notifyListeners();

    final stopwatch = Stopwatch()..start();
    final Move? aiMove = await _aiPlayer.chooseMove(
      state: _state,
      difficulty: _difficulty,
    );

    // Ensure a brief, readable thinking beat so AI responses feel natural
    final remainingDelay =
        GameConstants.aiThinkingMinDelayMs - stopwatch.elapsedMilliseconds;
    if (remainingDelay > 0) {
      await Future<void>.delayed(Duration(milliseconds: remainingDelay));
    }

    if (token != _sessionToken || _state.isGameOver) return;

    _isAiThinking = false;
    notifyListeners();

    if (aiMove != null) {
      await _executeMove(aiMove, saveUndoSnapshot: false);
    }
  }

  Future<void> _handleGameOver() async {
    if (_hasRecordedResult) return;
    _hasRecordedResult = true;

    final playerWon = _state.status == GameStatus.lightWon;
    final isDraw = _state.status == GameStatus.draw;

    if (playerWon) {
      unawaited(_soundService.playWin());
    } else if (!isDraw) {
      unawaited(_soundService.playLose());
    }

    await _settings.recordMatch(
      difficulty: _difficulty,
      playerWon: playerWon,
      isDraw: isDraw,
      playerCaptures: _state.lightCapturedCount,
      totalMoves: _state.moveHistory.length,
    );

    onGameEnded?.call();
  }

  void _refreshTurnDerivedData() {
    if (_state.isGameOver) {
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
}
