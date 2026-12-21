import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/online_game_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';
import 'online_game_screen.dart';

/// Online Multiplayer lobby allowing two players on separate devices to connect
/// via Firebase Realtime Database using Quick Match or a 6-digit Room Code.
class OnlineLobbyScreen extends StatefulWidget {
  const OnlineLobbyScreen({super.key});

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen> {
  late final TextEditingController _nameController;
  final TextEditingController _roomCodeController = TextEditingController();
  OnlineGameProvider? _onlineProvider;
  bool _navigatedToGame = false;

  @override
  void initState() {
    super.initState();
    final savedName = context.read<SettingsProvider>().playerName;
    _nameController = TextEditingController(text: savedName);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<OnlineGameProvider>();
    if (_onlineProvider != provider) {
      if (_onlineProvider?.onMatchStarted == _handleMatchStarted) {
        _onlineProvider!.onMatchStarted = null;
      }
      _onlineProvider = provider;
      _onlineProvider!.onMatchStarted = _handleMatchStarted;
    }
  }

  @override
  void dispose() {
    if (_onlineProvider?.onMatchStarted == _handleMatchStarted) {
      _onlineProvider!.onMatchStarted = null;
    }
    _nameController.dispose();
    _roomCodeController.dispose();
    super.dispose();
  }

  void _handleMatchStarted() {
    if (!mounted || _navigatedToGame) return;
    _navigatedToGame = true;
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const OnlineGameScreen(),
          ),
        )
        .then((_) {
      _navigatedToGame = false;
    });
  }

  String _effectivePlayerName() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return context.read<SettingsProvider>().strings.defaultPlayerName;
  }

  Future<void> _onQuickMatch() async {
    final online = context.read<OnlineGameProvider>();
    final ok = await online.startQuickMatch(playerName: _effectivePlayerName());
    if (ok && online.isMatchActive) {
      _handleMatchStarted();
    }
  }

  Future<void> _onCreateRoom() async {
    final online = context.read<OnlineGameProvider>();
    await online.createRoom(playerName: _effectivePlayerName());
  }

  Future<void> _onJoinRoom() async {
    final code = _roomCodeController.text.trim();
    if (code.isEmpty) return;
    final online = context.read<OnlineGameProvider>();
    final ok = await online.joinRoom(
      roomCode: code,
      playerName: _effectivePlayerName(),
    );
    if (ok && online.isMatchActive) {
      _handleMatchStarted();
    }
  }

  Future<void> _onRejoin() async {
    final online = context.read<OnlineGameProvider>();
    final ok = await online.rejoinSavedRoom();
    if (ok && online.isMatchActive) {
      _handleMatchStarted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final online = context.watch<OnlineGameProvider>();
    final strings = settings.strings;

    final activeRoomCode = settings.activeOnlineRoom;
    final isWaiting = online.isWaitingForOpponent;

    return PopScope(
      canPop: !isWaiting,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && isWaiting) {
          await online.cancelWaitingOrQuickMatch();
          if (context.mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.onlineLobbyTitle),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  // Firebase setup notice if platform config hasn't been added yet
                  if (!online.isFirebaseConfigured) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.accentAmber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.accentAmber.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: AppColors.accentAmber,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.firebaseSetupTitle,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.accentAmber,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  strings.firebaseSetupBody,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    height: 1.4,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Error banner
                  if (online.errorCode != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentCoral.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.accentCoral.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.accentCoral,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              strings.onlineErrorMessage(online.errorCode!),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.accentCoral,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            color: AppColors.accentCoral,
                            onPressed: online.clearError,
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Waiting Room Panel (active when creator or quick-match user is waiting)
                  if (isWaiting && online.room != null) ...[
                    _WaitingRoomCard(
                      roomCode: online.room!.roomCode,
                      isQuickMatch: online.isSearchingQuickMatch,
                      onCopyCode: () async {
                        await Clipboard.setData(
                          ClipboardData(text: online.room!.roomCode),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.codeCopied)),
                          );
                        }
                      },
                      onCancel: online.cancelWaitingOrQuickMatch,
                    ),
                  ] else ...[
                    // Rejoin Active Match Banner (if user disconnected from an ongoing room)
                    if (activeRoomCode != null && online.isFirebaseConfigured) ...[
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: AppColors.accentEmerald.withValues(alpha: 0.6),
                            width: 1.5,
                          ),
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.accentEmerald
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.replay_circle_filled_rounded,
                              color: AppColors.accentEmerald,
                            ),
                          ),
                          title: Text(
                            strings.rejoinActiveMatch,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            strings.rejoinRoomSubtitle(activeRoomCode),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: online.isBusy ? null : _onRejoin,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Player Display Name Card
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.playerNameLabel,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _nameController,
                              maxLength: 18,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                hintText: strings.playerNameHint,
                                counterText: '',
                                prefixIcon: const Icon(Icons.person_rounded),
                                filled: true,
                                fillColor: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.05),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Quick Match Card
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.accentTeal
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.flash_on_rounded,
                                    color: AppColors.accentTeal,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.quickMatchTitle,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        strings.quickMatchDescription,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.68),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed:
                                    online.isBusy ? null : _onQuickMatch,
                                icon: online.isBusy
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.public_rounded),
                                label: Text(strings.findMatch),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Create Private Room Card
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGold
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: AppColors.primaryGold,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.createRoomTitle,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        strings.createRoomDescription,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.68),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed:
                                    online.isBusy ? null : _onCreateRoom,
                                icon: const Icon(Icons.vpn_key_rounded),
                                label: Text(strings.createRoomTitle),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Join Room by Code Card
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.accentPurple
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.meeting_room_rounded,
                                    color: AppColors.accentPurple,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.joinRoomTitle,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        strings.joinRoomDescription,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.68),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _roomCodeController,
                                    keyboardType: TextInputType.number,
                                    maxLength: 6,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      hintText: strings.roomCodeHint,
                                      counterText: '',
                                      filled: true,
                                      fillColor: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.05),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton(
                                  onPressed: online.isBusy ? null : _onJoinRoom,
                                  child: Text(strings.join),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WaitingRoomCard extends StatelessWidget {
  const _WaitingRoomCard({
    required this.roomCode,
    required this.isQuickMatch,
    required this.onCopyCode,
    required this.onCancel,
  });

  final String roomCode;
  final bool isQuickMatch;
  final VoidCallback onCopyCode;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.watch<SettingsProvider>().strings;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const SizedBox(
              width: 44,
              height: 44,
              child: CircularProgressIndicator(strokeWidth: 3.5),
            ),
            const SizedBox(height: 18),
            Text(
              isQuickMatch
                  ? strings.searchingOpponent
                  : strings.waitingForOpponent,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              strings.shareRoomCodeHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
              child: Text(
                roomCode,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 6,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onCopyCode,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(strings.copyCode),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton(
                    onPressed: onCancel,
                    child: Text(strings.cancelWaiting),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
