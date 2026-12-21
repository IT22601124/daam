import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/move.dart';
import '../models/piece.dart';
import '../providers/online_game_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';
import '../utils/game_constants.dart';
import '../widgets/daam_board.dart';
import '../widgets/game_status.dart';
import 'settings_screen.dart';

/// Interactive Online 2-Player Daam board screen synced over Firebase Realtime
/// Database with automatic board flip for Player 2, live turn countdown, and
/// opponent presence indicators.
class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({super.key});

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _moveAnimController;
  OnlineGameProvider? _onlineProvider;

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
    final provider = context.read<OnlineGameProvider>();
    if (_onlineProvider != provider) {
      _detachCallbacks();
      _onlineProvider = provider;
      _onlineProvider!.onAnimateMove = _animateMove;
      _onlineProvider!.onGameEnded = _showOnlineGameOverModal;
    }
  }

  void _detachCallbacks() {
    if (_onlineProvider != null) {
      if (_onlineProvider!.onAnimateMove == _animateMove) {
        _onlineProvider!.onAnimateMove = null;
      }
      if (_onlineProvider!.onGameEnded == _showOnlineGameOverModal) {
        _onlineProvider!.onGameEnded = null;
      }
    }
  }

  @override
  void dispose() {
    _detachCallbacks();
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

  void _showOnlineGameOverModal() {
    if (!mounted) return;
    final online = context.read<OnlineGameProvider>();
    if (!online.isMatchFinished) return;

    final strings = context.read<SettingsProvider>().strings;
    final mySide = online.mySide ?? PlayerSide.light;
    final winner = online.resolvedWinner;
    final isDraw = online.resolvedIsDraw;
    final isWin = !isDraw && winner == mySide;

    final accentColor = isWin
        ? AppColors.accentEmerald
        : isDraw
            ? AppColors.primaryGold
            : AppColors.accentCoral;

    final headline = isWin
        ? strings.victory
        : isDraw
            ? strings.matchDrawn
            : strings.opponentWins;

    final opponentName =
        online.opponentPlayerInfo?.name ?? strings.opponentFallback;
    final winnerLabel = isWin
        ? strings.winnerOnline(strings.you)
        : isDraw
            ? strings.resultDraw
            : strings.winnerOnline(opponentName);

    final myCaptures = mySide == PlayerSide.light
        ? online.state.lightCapturedCount
        : online.state.darkCapturedCount;
    final oppCaptures = mySide == PlayerSide.light
        ? online.state.darkCapturedCount
        : online.state.lightCapturedCount;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        final theme = Theme.of(dialogCtx);
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.65),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.22),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.16),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    isWin
                        ? Icons.emoji_events_rounded
                        : isDraw
                            ? Icons.handshake_rounded
                            : Icons.public_rounded,
                    size: 38,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  headline,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  winnerLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  strings.onlineEndReasonDescription(online.resolvedEndReason),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _OnlineSummaryMetric(
                          label: strings.youCaptured,
                          value: '$myCaptures',
                          color: AppColors.accentTeal,
                        ),
                      ),
                      Expanded(
                        child: _OnlineSummaryMetric(
                          label: strings.opponentCaptured,
                          value: '$oppCaptures',
                          color: AppColors.accentCoral,
                        ),
                      ),
                      Expanded(
                        child: _OnlineSummaryMetric(
                          label: strings.totalMoves,
                          value: '${online.state.moveHistory.length}',
                          color: AppColors.primaryGold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.of(dialogCtx).pop();
                      await online.leaveMatch();
                      if (mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.public_rounded),
                    label: Text(strings.backToLobby),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(strings.reviewFinalBoard),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmResign(OnlineGameProvider online) async {
    if (online.isMatchFinished) return;
    final strings = context.read<SettingsProvider>().strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.resignDialogTitle),
        content: Text(strings.resignDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentCoral,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.resign),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await online.resignMatch();
    }
  }

  Future<void> _confirmLeave(OnlineGameProvider online) async {
    if (online.isMatchFinished) {
      await online.leaveMatch();
      if (mounted) Navigator.of(context).pop();
      return;
    }

    final strings = context.read<SettingsProvider>().strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.leaveDialogTitle),
        content: Text(strings.leaveOnlineDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.keepPlaying),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.backToLobby),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await online.leaveMatch();
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = context.watch<OnlineGameProvider>();
    final settings = context.watch<SettingsProvider>();
    final strings = settings.strings;
    final state = online.state;
    final board = state.board;
    final palette = settings.boardPalette;

    final mySide = online.mySide ?? PlayerSide.light;
    final opponentSide = mySide.opponent;

    final myPieces = board.countPieces(mySide);
    final myKings = board.countKings(mySide);
    final myCaptures = mySide == PlayerSide.light
        ? state.lightCapturedCount
        : state.darkCapturedCount;

    final oppPieces = board.countPieces(opponentSide);
    final oppKings = board.countKings(opponentSide);
    final oppCaptures = opponentSide == PlayerSide.light
        ? state.lightCapturedCount
        : state.darkCapturedCount;

    final isMyTurnActive =
        !online.isMatchFinished && state.currentTurn == mySide;
    final isOppTurnActive =
        !online.isMatchFinished && state.currentTurn == opponentSide;

    final myName = online.myPlayerInfo?.name ?? strings.you;
    final oppName =
        online.opponentPlayerInfo?.name ?? strings.opponentFallback;
    final roomCode = online.room?.roomCode ?? '------';

    final timerLow = online.remainingTurnSeconds <= 10;

    return PopScope(
      canPop: online.isMatchFinished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmLeave(online);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => _confirmLeave(online),
          ),
          title: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.roomHeader(roomCode)),
              Text(
                '${strings.moveCountLabel(state.moveHistory.length)} • ${strings.turnTimerBadge(online.remainingTurnSeconds)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: timerLow && !online.isMatchFinished
                          ? AppColors.accentCoral
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.65),
                      fontWeight:
                          timerLow ? FontWeight.w800 : FontWeight.w500,
                    ),
              ),
            ],
          ),
          actions: [
            if (online.isMatchFinished)
              IconButton(
                tooltip: strings.showResult,
                icon: const Icon(Icons.emoji_events_rounded),
                onPressed: _showOnlineGameOverModal,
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
                    // 1. Opponent Status Card (Top)
                    PlayerStatusCard(
                      side: opponentSide,
                      title: oppName,
                      subtitle: online.isMatchFinished
                          ? strings.matchFinished
                          : (!online.isOpponentOnline
                              ? strings.opponentReconnecting
                              : (isOppTurnActive
                                  ? strings.opponentTurn
                                  : strings.opponentOnline)),
                      remainingPieces: oppPieces,
                      kingCount: oppKings,
                      capturedOpponentCount: oppCaptures,
                      isActiveTurn: isOppTurnActive,
                      isThinking: isOppTurnActive && !online.isOpponentOnline,
                      palette: palette,
                    ),

                    const SizedBox(height: 8),

                    // Turn notice / mandatory capture / last move strip
                    SizedBox(
                      height: 32,
                      child: Center(
                        child: online.statusNotice != null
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
                                  online.statusNotice!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              )
                            : (isMyTurnActive && online.hasMandatoryCapture)
                                ? MandatoryCaptureBanner(
                                    captureCount:
                                        online.mandatoryCaptureMaxCount,
                                  )
                                : online.isSubmittingMove
                                    ? Text(
                                        strings.sendingMove,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      )
                                    : state.lastMove != null
                                        ? Text(
                                            strings.lastMoveText(
                                              state.lastMove!
                                                  .notation(board.size),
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
                                            isMyTurnActive
                                                ? strings.tapPieceToBegin
                                                : strings.opponentTurn,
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

                    // 2. Centered Interactive Daam Board (Flipped for Dark / Player 2)
                    Expanded(
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _moveAnimController,
                          builder: (context, _) {
                            return DaamBoard(
                              board: board,
                              palette: palette,
                              onSquareTapped: online.handleSquareTap,
                              selectedPosition: online.selectedPosition,
                              validDestinations: online.validDestinations,
                              captureDestinations: online.captureDestinations,
                              previewPaths: online.previewPaths,
                              forcedCaptureOrigins: isMyTurnActive
                                  ? online.forcedCaptureOrigins
                                  : const {},
                              lastMove: state.lastMove,
                              showCoordinates: settings.showCoordinates,
                              showHints: settings.showHints,
                              isInteractive: online.isMyTurn,
                              flipBoard: online.shouldFlipBoard,
                              animatingPiece: online.animatingPiece,
                              animatingMove: online.animatingMove,
                              animationProgress: _moveAnimController.value,
                              pendingCapturedPieces:
                                  online.pendingCapturedPieces,
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // 3. Local Player Status Card (Bottom)
                    PlayerStatusCard(
                      side: mySide,
                      title: '$myName (${strings.you})',
                      subtitle: isMyTurnActive
                          ? (online.hasMandatoryCapture
                              ? strings.yourTurnCaptureRequired
                              : strings.yourTurn)
                          : (online.isMatchFinished
                              ? strings.matchFinished
                              : strings.waiting),
                      remainingPieces: myPieces,
                      kingCount: myKings,
                      capturedOpponentCount: myCaptures,
                      isActiveTurn: isMyTurnActive,
                      palette: palette,
                    ),

                    const SizedBox(height: 10),

                    // 4. Online Controls Bar (Sound, Resign, Leave)
                    _OnlineControlsBar(
                      soundEnabled: settings.soundEnabled,
                      canResign: !online.isMatchFinished,
                      onToggleSound: settings.toggleSound,
                      onResign: () => _confirmResign(online),
                      onLeave: () => _confirmLeave(online),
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

class _OnlineControlsBar extends StatelessWidget {
  const _OnlineControlsBar({
    required this.soundEnabled,
    required this.canResign,
    required this.onToggleSound,
    required this.onResign,
    required this.onLeave,
  });

  final bool soundEnabled;
  final bool canResign;
  final VoidCallback onToggleSound;
  final VoidCallback onResign;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.watch<SettingsProvider>().strings;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _OnlineActionButton(
            icon: soundEnabled
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            label: soundEnabled ? strings.soundOn : strings.muted,
            isHighlighted: soundEnabled,
            onTap: onToggleSound,
          ),
          _OnlineActionButton(
            icon: Icons.flag_rounded,
            label: strings.resign,
            enabled: canResign,
            accentColor: AppColors.accentCoral,
            onTap: onResign,
          ),
          _OnlineActionButton(
            icon: Icons.home_rounded,
            label: strings.menu,
            onTap: onLeave,
          ),
        ],
      ),
    );
  }
}

class _OnlineActionButton extends StatelessWidget {
  const _OnlineActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.isHighlighted = false,
    this.accentColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool isHighlighted;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = !enabled
        ? theme.colorScheme.onSurface.withValues(alpha: 0.3)
        : accentColor ??
            (isHighlighted
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface);

    return Expanded(
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnlineSummaryMetric extends StatelessWidget {
  const _OnlineSummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}
