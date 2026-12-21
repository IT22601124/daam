import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/move.dart';
import '../models/piece.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/game_constants.dart';
import '../widgets/daam_board.dart';
import '../widgets/game_controls.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/game_status.dart';
import 'settings_screen.dart';

/// Main interactive gameplay screen featuring the centered 12x12 Daam board,
/// animated piece hops, player/AI banners, mandatory capture notices, and controls.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _moveAnimController;
  GameProvider? _gameProvider;

  @override
  void initState() {
    super.initState();
    _moveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: GameConstants.pieceStepDurationMs),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<GameProvider>();
    if (_gameProvider != provider) {
      _detachProviderCallbacks();
      _gameProvider = provider;
      _gameProvider!.onAnimateMove = _animateMove;
      _gameProvider!.onGameEnded = _showGameOverModal;
    }
  }

  void _detachProviderCallbacks() {
    if (_gameProvider != null) {
      if (_gameProvider!.onAnimateMove == _animateMove) {
        _gameProvider!.onAnimateMove = null;
      }
      if (_gameProvider!.onGameEnded == _showGameOverModal) {
        _gameProvider!.onGameEnded = null;
      }
    }
  }

  @override
  void dispose() {
    _detachProviderCallbacks();
    _moveAnimController.dispose();
    super.dispose();
  }

  Future<void> _animateMove(Move move) async {
    if (!mounted) return;
    final hops = math.max(1, move.hopCount);
    _moveAnimController.duration = Duration(
      milliseconds: GameConstants.pieceStepDurationMs * hops,
    );
    _moveAnimController.reset();
    try {
      await _moveAnimController.forward().orCancel;
    } on TickerCanceled {
      // Safe cancellation if screen is disposed mid-animation
    }
  }

  void _showGameOverModal() {
    if (!mounted) return;
    final game = context.read<GameProvider>();
    if (!game.state.isGameOver) return;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => GameOverDialog(
        state: game.state,
        difficulty: game.difficulty,
        onPlayAgain: () {
          Navigator.of(dialogContext).pop();
          game.restartGame();
        },
        onBackToMenu: () {
          Navigator.of(dialogContext).pop();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _confirmRestart(GameProvider game) async {
    if (game.state.moveHistory.isEmpty || game.state.isGameOver) {
      game.restartGame();
      return;
    }

    final strings = context.read<SettingsProvider>().strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.restartDialogTitle),
        content: Text(strings.restartDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.restart),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      game.restartGame();
    }
  }

  Future<void> _confirmExit(GameProvider game) async {
    if (game.state.moveHistory.isEmpty || game.state.isGameOver) {
      Navigator.of(context).pop();
      return;
    }

    final strings = context.read<SettingsProvider>().strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.leaveDialogTitle),
        content: Text(strings.leaveDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.keepPlaying),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.mainMenu),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final settings = context.watch<SettingsProvider>();
    final strings = settings.strings;
    final state = game.state;
    final board = state.board;
    final palette = settings.boardPalette;

    final darkPieces = board.countPieces(PlayerSide.dark);
    final darkKings = board.countKings(PlayerSide.dark);
    final lightPieces = board.countPieces(PlayerSide.light);
    final lightKings = board.countKings(PlayerSide.light);

    final isDarkTurn = !state.isGameOver && state.currentTurn == PlayerSide.dark;
    final isLightTurn =
        !state.isGameOver && state.currentTurn == PlayerSide.light;

    return PopScope(
      canPop: state.moveHistory.isEmpty || state.isGameOver,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExit(game);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => _confirmExit(game),
          ),
          title: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.gameTitle),
              Text(
                strings.moveAndDifficulty(
                  state.moveHistory.length,
                  game.difficulty,
                ),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.65),
                    ),
              ),
            ],
          ),
          actions: [
            if (state.isGameOver)
              IconButton(
                tooltip: strings.showResult,
                icon: const Icon(Icons.emoji_events_rounded),
                onPressed: _showGameOverModal,
              ),
            IconButton(
              tooltip: strings.settings,
              icon: const Icon(Icons.settings_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: [
                    // 1. Computer / AI Status Card (Top)
                    PlayerStatusCard(
                      side: PlayerSide.dark,
                      title: strings.computer,
                      subtitle: isDarkTurn
                          ? strings.aiTurn
                          : (state.isGameOver
                              ? strings.matchFinished
                              : strings.waiting),
                      remainingPieces: darkPieces,
                      kingCount: darkKings,
                      capturedOpponentCount: state.darkCapturedCount,
                      isActiveTurn: isDarkTurn,
                      isThinking: game.isAiThinking,
                      difficulty: game.difficulty,
                      palette: palette,
                    ),

                    const SizedBox(height: 8),

                    // Optional mandatory capture or tap feedback notice on human turn
                    SizedBox(
                      height: 32,
                      child: Center(
                        child: game.statusNotice != null
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .error
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .error
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Text(
                                  game.statusNotice!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              )
                            : (isLightTurn && game.hasMandatoryCapture)
                                ? MandatoryCaptureBanner(
                                    captureCount: game.mandatoryCaptureMaxCount,
                                  )
                                : state.lastMove != null
                                    ? Text(
                                        strings.lastMoveText(
                                          state.lastMove!.notation(board.size),
                                          state.lastMove!.promotesToKing,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                                  .withValues(alpha: 0.6),
                                            ),
                                      )
                                    : Text(
                                        strings.tapPieceToBegin,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                                  .withValues(alpha: 0.6),
                                            ),
                                      ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    // 2. Centered Interactive Daam Board
                    Expanded(
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _moveAnimController,
                          builder: (context, _) {
                            return DaamBoard(
                              board: board,
                              palette: palette,
                              onSquareTapped: game.handleSquareTap,
                              selectedPosition: game.selectedPosition,
                              validDestinations: game.validDestinations,
                              captureDestinations: game.captureDestinations,
                              previewPaths: game.previewPaths,
                              forcedCaptureOrigins: isLightTurn
                                  ? game.forcedCaptureOrigins
                                  : const {},
                              lastMove: state.lastMove,
                              showCoordinates: settings.showCoordinates,
                              showHints: settings.showHints,
                              isInteractive: game.isHumanTurn,
                              animatingPiece: game.animatingPiece,
                              animatingMove: game.animatingMove,
                              animationProgress: _moveAnimController.value,
                              pendingCapturedPieces: game.pendingCapturedPieces,
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // 3. Human Player Status Card (Bottom)
                    PlayerStatusCard(
                      side: PlayerSide.light,
                      title: strings.you,
                      subtitle: isLightTurn
                          ? (game.hasMandatoryCapture
                              ? strings.yourTurnCaptureRequired
                              : strings.yourTurn)
                          : (state.isGameOver
                              ? strings.matchFinished
                              : strings.waiting),
                      remainingPieces: lightPieces,
                      kingCount: lightKings,
                      capturedOpponentCount: state.lightCapturedCount,
                      isActiveTurn: isLightTurn,
                      palette: palette,
                    ),

                    const SizedBox(height: 10),

                    // 4. Bottom Controls Bar
                    GameControlsBar(
                      canUndo: game.canUndo,
                      soundEnabled: settings.soundEnabled,
                      onUndo: game.undoLastTurn,
                      onRestart: () => _confirmRestart(game),
                      onToggleSound: settings.toggleSound,
                      onExit: () => _confirmExit(game),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
