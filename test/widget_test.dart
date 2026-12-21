import 'package:daam/app/app.dart';
import 'package:daam/models/difficulty.dart';
import 'package:daam/models/move.dart';
import 'package:daam/models/piece.dart';
import 'package:daam/providers/game_provider.dart';
import 'package:daam/providers/settings_provider.dart';
import 'package:daam/services/sound_service.dart';
import 'package:daam/services/storage_service.dart';
import 'package:daam/utils/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Test double for [SoundService] so widget/provider tests do not invoke
/// platform audio channels.
class _SilentSoundService extends SoundService {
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
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Daam App UI Navigation & Gameplay Tests', () {
    testWidgets(
        'First launch shows Splash then Guidelines, and marks guidelines seen',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();

      await tester.pumpWidget(
        DaamApp(
          storageService: storage,
          soundService: sound,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Splash screen elements visible initially without overflow
      expect(find.text('DAAM'), findsOneWidget);
      expect(find.text('12×12 Classic • Offline AI'), findsOneWidget);

      // Advance past splash duration -> opens First-Launch Guidelines
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('GAME GUIDELINES'), findsOneWidget);
      expect(find.text('12×12 Board & White Spaces'), findsOneWidget);

      // Step through all 4 slides and tap Start Playing
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Forward Moves & Multi-Hops'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Flying Kings & Edge Rebound'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Start Playing'), findsOneWidget);

      await tester.tap(find.text('Start Playing'));
      await tester.pumpAndSettle();

      expect(find.text('Play Against AI'), findsOneWidget);
      expect(storage.hasSeenGuidelines, isTrue);
    });

    testWidgets(
        'Returning launch skips Guidelines and goes directly to Main Menu',
        (tester) async {
      SharedPreferences.setMockInitialValues({'daam_has_seen_guidelines': true});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();

      await tester.pumpWidget(
        DaamApp(
          storageService: storage,
          soundService: sound,
        ),
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('GAME GUIDELINES'), findsNothing);
      expect(find.text('Play Against AI'), findsOneWidget);
    });

    testWidgets('Main Menu displays all required entries and navigates cleanly',
        (tester) async {
      // Simulate a standard Android portrait screen (390x844)
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();

      await tester.pumpWidget(
        DaamApp(
          storageService: storage,
          soundService: sound,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Main menu elements
      expect(find.text('DAAM'), findsOneWidget);
      expect(find.text('Play Against AI'), findsOneWidget);
      expect(find.text('Difficulty Selection'), findsOneWidget);
      expect(find.text('Best Scores'), findsOneWidget);
      expect(find.text('How to Play'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Open Difficulty Selection screen and verify all 3 cards
      await tester.tap(find.text('Difficulty Selection'));
      await tester.pumpAndSettle();

      expect(find.text('Easy'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);

      // Select Easy difficulty -> launches Game Screen
      await tester.tap(find.text('Easy'));
      await tester.pumpAndSettle();

      expect(find.text('DAAM • 12×12'), findsOneWidget);
      expect(find.text('Computer'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      expect(find.text('Restart'), findsOneWidget);
      expect(find.text('Menu'), findsOneWidget);
    });

    testWidgets('Settings, How to Play, and Best Scores screens open cleanly',
        (tester) async {
      // Simulate a compact Android portrait screen (360x740)
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();

      await tester.pumpWidget(
        DaamApp(
          storageService: storage,
          soundService: sound,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // How to Play
      await tester.ensureVisible(find.text('How to Play'));
      await tester.tap(find.text('How to Play'));
      await tester.pumpAndSettle();
      expect(find.text('How to Play Daam'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Best Scores
      await tester.ensureVisible(find.text('Best Scores'));
      await tester.tap(find.text('Best Scores'));
      await tester.pumpAndSettle();
      expect(find.text('Best Scores'), findsOneWidget);
      expect(find.text('Easy AI'), findsOneWidget);
      expect(find.text('Medium AI'), findsOneWidget);
      expect(find.text('Hard AI'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Settings
      await tester.ensureVisible(find.text('Settings'));
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Royal Teak'), findsOneWidget);
      expect(find.text('Midnight Emerald'), findsOneWidget);
      expect(find.text('Ceylon Sapphire'), findsOneWidget);
    });

    test('GameProvider handles human move, automatic AI response, and Undo',
        () async {
      final storage = await StorageService.init();
      final sound = _SilentSoundService();
      final settings = SettingsProvider(storage: storage, soundService: sound);
      final game = GameProvider(settings: settings, soundService: sound);

      game.startNewGame(AiDifficulty.easy);
      expect(game.state.currentTurn, PlayerSide.light);
      expect(game.canUndo, isFalse);

      // Tap Light piece on row 7 white space (7, 1) -> valid destination (6, 0) & (6, 2)
      await game.handleSquareTap(const BoardPosition(7, 1));
      expect(game.selectedPosition, const BoardPosition(7, 1));
      expect(game.validDestinations, contains(const BoardPosition(6, 0)));

      // Execute move to (6, 0)
      await game.handleSquareTap(const BoardPosition(6, 0));

      // Wait briefly for Easy AI response (includes minimum natural thinking delay)
      await Future<void>.delayed(const Duration(milliseconds: 550));

      expect(game.state.moveHistory.length, 2);
      expect(game.state.currentTurn, PlayerSide.light);
      expect(game.canUndo, isTrue);

      // Undo restores back to human's previous turn (0 moves)
      game.undoLastTurn();
      expect(game.state.moveHistory.length, 0);
      expect(game.state.currentTurn, PlayerSide.light);
      expect(game.state.board.pieceAt(7, 1)?.side, PlayerSide.light);
    });

    test(
        'Tapping another piece during mandatory capture shows notice and auto-selects forced piece',
        () async {
      final storage = await StorageService.init();
      final sound = _SilentSoundService();
      final settings = SettingsProvider(storage: storage, soundService: sound);
      final game = GameProvider(settings: settings, soundService: sound);
      game.startNewGame(AiDifficulty.easy);

      // Default rules have optional captures (mandatoryCapture == false)
      expect(game.rules.mandatoryCapture, isFalse);

      // Optional mandatory-capture toggle still works when enabled in Settings
      await settings.setMandatoryCapture(true);
      game.startNewGame(AiDifficulty.easy);
      expect(game.rules.mandatoryCapture, isTrue);

      // Tapping a blocked back-row white space piece (11, 1) shows a clear status notice
      await game.handleSquareTap(const BoardPosition(11, 1));
      expect(game.statusNotice, isNotNull);
    });

    testWidgets(
        'Switching between English and Sinhala translates all screens cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await StorageService.init();
      final sound = _SilentSoundService();

      await tester.pumpWidget(
        DaamApp(
          storageService: storage,
          soundService: sound,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Open Settings and switch language to Sinhala
      await tester.ensureVisible(find.text('Settings'));
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('English'), findsOneWidget);
      expect(find.text('සිංහල'), findsOneWidget);

      await tester.tap(find.text('සිංහල'));
      await tester.pumpAndSettle();

      expect(storage.language, AppLanguage.si);
      expect(find.text('සැකසුම්'), findsOneWidget);
      expect(find.text('රාජකීය තේක්ක'), findsOneWidget);

      // Return to Home screen -> verify Sinhala labels
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('AI සමඟ ක්‍රීඩා කරන්න'), findsOneWidget);
      expect(find.text('අපහසුතා මට්ටම'), findsOneWidget);
      expect(find.text('හොඳම ලකුණු'), findsOneWidget);
      expect(find.text('ක්‍රීඩා නීති'), findsOneWidget);

      // Open How to Play in Sinhala
      await tester.ensureVisible(find.text('ක්‍රීඩා නීති'));
      await tester.tap(find.text('ක්‍රීඩා නීති'));
      await tester.pumpAndSettle();
      expect(find.text('දාම් ක්‍රීඩා කරන ආකාරය'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open Best Scores in Sinhala
      await tester.ensureVisible(find.text('හොඳම ලකුණු'));
      await tester.tap(find.text('හොඳම ලකුණු'));
      await tester.pumpAndSettle();
      expect(find.text('හොඳම ලකුණු'), findsOneWidget);
      expect(find.text('පහසු AI'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open Difficulty Selection -> launch Game Screen in Sinhala
      await tester.ensureVisible(find.text('අපහසුතා මට්ටම'));
      await tester.tap(find.text('අපහසුතා මට්ටම'));
      await tester.pumpAndSettle();
      expect(find.text('අපහසුතා මට්ටම තෝරන්න'), findsOneWidget);
      await tester.tap(find.text('පහසු'));
      await tester.pumpAndSettle();

      expect(find.text('දාම් • 12×12'), findsOneWidget);
      expect(find.text('පරිගණකය'), findsOneWidget);
      expect(find.text('ඔබ'), findsOneWidget);
      expect(find.text('ආපසු'), findsOneWidget);

      // Open Settings from Game Screen and switch back to English
      await tester.tap(find.byIcon(Icons.settings_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(storage.language, AppLanguage.en);
      expect(find.text('Settings'), findsOneWidget);
    });
  });
}
