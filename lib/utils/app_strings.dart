import '../models/difficulty.dart';
import '../models/game_state.dart';
import '../models/online_match.dart';
import '../services/online_match_service.dart';
import 'app_colors.dart';

/// Supported UI languages for Sri Lankan Daam.
enum AppLanguage {
  en,
  si,
}

extension AppLanguageX on AppLanguage {
  String get code => name;

  String get nativeLabel => this == AppLanguage.en ? 'English' : 'සිංහල';

  String get shortLabel => this == AppLanguage.en ? 'EN' : 'සිං';

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (e) => e.code == code,
      orElse: () => AppLanguage.en,
    );
  }
}

/// Complete offline English and Sinhala (සිංහල) string catalog.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  bool get isSinhala => language == AppLanguage.si;

  String _t(String en, String si) => isSinhala ? si : en;

  // --- Brand & Splash ---
  String get appMaterialTitle => _t(
        'Daam - Sri Lankan Board Game',
        'දාම් - ශ්‍රී ලාංකික පුවරු ක්‍රීඩාව',
      );
  String get appName => 'DAAM';
  String get sinhalaTitle => 'දාම්';
  String get appSubtitle => _t(
        'Traditional Sri Lankan Board Game',
        'සාම්ප්‍රදායික ශ්‍රී ලාංකික පුවරු ක්‍රීඩාව',
      );
  String get splashTagline => _t(
        '12×12 Classic • Offline AI',
        '12×12 සාම්ප්‍රදායික • නොබැඳි AI',
      );
  String get offlineFooterBadge => _t(
        '100% Offline • 12×12 Classic Daam',
        '100% නොබැඳි • 12×12 සාම්ප්‍රදායික දාම්',
      );
  String get onlineMultiplayer =>
      _t('Online Multiplayer', 'ඔන්ලයින් බහු-ක්‍රීඩක');
  String get onlineMultiplayerSubtitle => _t(
        'Play 2-player matches over the internet',
        'අන්තර්ජාලය හරහා මිතුරන් සමඟ ක්‍රීඩා කරන්න',
      );

  // --- Main Menu ---
  String get playAgainstAi => _t('Play Against AI', 'AI සමඟ ක්‍රීඩා කරන්න');
  String quickMatchSubtitle(AiDifficulty diff) => _t(
        'Quick Match • ${difficultyTitle(diff)} AI',
        'ක්ෂණික තරඟය • ${difficultyTitle(diff)} AI',
      );
  String get difficultySelection => _t('Difficulty Selection', 'අපහසුතා මට්ටම');
  String currentDifficultySubtitle(AiDifficulty diff) => _t(
        'Current: ${difficultyTitle(diff)} (${difficultyTagline(diff)})',
        'වත්මන්: ${difficultyTitle(diff)} (${difficultyTagline(diff)})',
      );
  String get bestScores => _t('Best Scores', 'හොඳම ලකුණු');
  String get bestScoresEmptySubtitle => _t(
        'Track wins, streaks & fastest victories',
        'ජයග්‍රහණ, පෙළ සහ වේගවත්ම ජය බලන්න',
      );
  String bestScoresStatsSubtitle(int wins, int bestStreak) => _t(
        '$wins wins • Best streak: $bestStreak',
        'ජය $wins • හොඳම පෙළ: $bestStreak',
      );
  String get howToPlay => _t('How to Play', 'ක්‍රීඩා නීති');
  String get howToPlaySubtitle => _t(
        'Traditional 12×12 Sri Lankan Daam rules',
        'සාම්ප්‍රදායික 12×12 ශ්‍රී ලාංකික දාම් නීති',
      );
  String get settings => _t('Settings', 'සැකසුම්');
  String settingsSubtitle(BoardThemeType theme) => _t(
        'Board theme (${boardThemeName(theme)}), sound & hints',
        'පුවරු තේමාව (${boardThemeName(theme)}), ශබ්ද හා භාෂාව',
      );

  // --- Difficulties ---
  String difficultyTitle(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.easy:
        return _t('Easy', 'පහසු');
      case AiDifficulty.medium:
        return _t('Medium', 'මධ්‍යම');
      case AiDifficulty.hard:
        return _t('Hard', 'අපහසු');
    }
  }

  String difficultyTagline(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.easy:
        return _t('Casual Village Play', 'සාමාන්‍ය ක්‍රීඩාව');
      case AiDifficulty.medium:
        return _t('Tactical Challenger', 'උපක්‍රමශීලී අභියෝගය');
      case AiDifficulty.hard:
        return _t('Grandmaster Daam', 'ප්‍රවීණ දාම් ක්‍රීඩකයා');
    }
  }

  String difficultyDescription(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.easy:
        return _t(
          'Great for learning traditional Daam rules. Plays relaxed legal moves with basic capture awareness.',
          'දාම් නීති ඉගෙන ගැනීමට ඉතා සුදුසුයි. සරල නීත්‍යානුකූල පියවර සමඟ ක්‍රීඩා කරයි.',
        );
      case AiDifficulty.medium:
        return _t(
          'Uses Minimax lookahead to spot multi-jumps, protect pieces, and push for Kings.',
          'Minimax ඇල්ගොරිතමය මගින් ඉත්තන් ආරක්ෂා කරමින් සහ දාම් රජුන් සාදමින් ක්‍රීඩා කරයි.',
        );
      case AiDifficulty.hard:
        return _t(
          'Deep Alpha-Beta search with positional strategy, center control, and sharp endgame play.',
          'ගැඹුරු Alpha-Beta උපක්‍රම සමඟ ප්‍රබල අවසන් තරඟ ක්‍රීඩාවක් ඉදිරිපත් කරයි.',
        );
    }
  }

  String difficultyEngineBadge(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.easy:
        return _t('Smart Legal Play', 'සරල AI');
      case AiDifficulty.medium:
        return _t(
          'Minimax AI • Depth ${diff.searchDepth}',
          'Minimax AI • ගැඹුර ${diff.searchDepth}',
        );
      case AiDifficulty.hard:
        return _t(
          'Alpha-Beta AI • Depth ${diff.searchDepth}',
          'Alpha-Beta AI • ගැඹුර ${diff.searchDepth}',
        );
    }
  }

  String get selectDifficultyTitle =>
      _t('Select Difficulty', 'අපහසුතා මට්ටම තෝරන්න');
  String get chooseChallenger => _t(
        'Choose your offline AI challenger',
        'ඔබේ නොබැඳි AI ප්‍රතිවාදියා තෝරන්න',
      );
  String get selectedBadge => _t('SELECTED', 'තෝරා ඇත');
  String get noGamesYet => _t('No games yet', 'තවම තරඟ නැත');
  String difficultyRecord(int wins, int losses, double winRate) => _t(
        '${wins}W - ${losses}L (${winRate.toStringAsFixed(0)}%)',
        'ජය $wins - පරාජ $losses (${winRate.toStringAsFixed(0)}%)',
      );

  // --- Board Themes ---
  String boardThemeName(BoardThemeType theme) {
    switch (theme) {
      case BoardThemeType.royalTeak:
        return _t('Royal Teak', 'රාජකීය තේක්ක');
      case BoardThemeType.midnightEmerald:
        return _t('Midnight Emerald', 'රාත්‍රී මරකත');
      case BoardThemeType.ceylonSapphire:
        return _t('Ceylon Sapphire', 'ලංකා නිල්මැණික්');
    }
  }

  String boardThemeSubtitle(BoardThemeType theme) {
    switch (theme) {
      case BoardThemeType.royalTeak:
        return _t('Warm traditional Sri Lankan wood', 'සාම්ප්‍රදායික තේක්ක ලී පෙනුම');
      case BoardThemeType.midnightEmerald:
        return _t('Dark emerald & obsidian finish', 'අඳුරු මරකත හා කළු පෙනුම');
      case BoardThemeType.ceylonSapphire:
        return _t('Modern royal sapphire & marble', 'නවීන නිල්මැණික් හා කිරිගරුඬ');
    }
  }

  // --- Game Screen ---
  String get gameTitle => _t('DAAM • 12×12', 'දාම් • 12×12');
  String moveAndDifficulty(int moves, AiDifficulty diff) => _t(
        'Move $moves • ${difficultyTitle(diff)} AI',
        'පියවර $moves • ${difficultyTitle(diff)} AI',
      );
  String get computer => _t('Computer', 'පරිගණකය');
  String get you => _t('You', 'ඔබ');
  String get aiTurn => _t('AI Turn', 'පරිගණක වාරය');
  String get yourTurn => _t('Your Turn', 'ඔබේ වාරය');
  String get yourTurnCaptureRequired =>
      _t('Your Turn • Capture Required', 'ඔබේ වාරය • කැපීම අනිවාර්යයි');
  String get thinking => _t('Thinking...', 'සිතමින්...');
  String get waiting => _t('Waiting', 'රැඳී සිටින්න');
  String get matchFinished => _t('Match Finished', 'තරඟය අවසන්');
  String get piecesLeftTooltip => _t('Pieces left', 'ඉතිරි ඉත්තන්');
  String get kingsTooltip => _t('Kings (Dama)', 'දාම් රජුන්');
  String get capturedPiecesTooltip =>
      _t('Captured opponent pieces', 'කැපූ ප්‍රතිවාදී ඉත්තන්');
  String get tapPieceToBegin => _t(
        'Your turn — tap one of your pieces to begin',
        'ඔබේ වාරය — ආරම්භ කිරීමට ඉත්තෙකු ස්පර්ශ කරන්න',
      );
  String lastMoveText(String notation, bool promoted) {
    final promo = promoted
        ? _t('  •  Crowned King!', '  •  දාම් රජෙකු විය!')
        : '';
    return _t('Last move: $notation$promo', 'අවසන් පියවර: $notation$promo');
  }

  String mandatoryCaptureBanner(int count) => count > 1
      ? _t(
          'Mandatory Capture • Must take $count pieces',
          'අනිවාර්ය කැපීම • ඉත්තන් $count ක් කැපිය යුතුයි',
        )
      : _t('Mandatory Capture Available', 'අනිවාර්ය කැපීමක් ඇත');

  String mandatoryCaptureNotice(int count) => count > 1
      ? _t(
          'Mandatory capture! Jump $count pieces with the highlighted piece.',
          'අනිවාර්ය කැපීම! ලකුණු කළ ඉත්තාගෙන් ඉත්තන් $count ක් කපන්න.',
        )
      : _t(
          'Mandatory capture! Jump with the highlighted piece.',
          'අනිවාර්ය කැපීම! ලකුණු කළ ඉත්තාගෙන් කපන්න.',
        );

  String get blockedPieceNotice => _t(
        'That piece has no legal moves right now.',
        'මෙම ඉත්තාට දැන් ගමන් කළ නොහැක.',
      );

  // Controls & Dialogs
  String get undo => _t('Undo', 'ආපසු');
  String get restart => _t('Restart', 'නැවත');
  String get soundOn => _t('Sound On', 'ශබ්දය');
  String get muted => _t('Muted', 'නිශ්ශබ්ද');
  String get menu => _t('Menu', 'මෙනුව');
  String get showResult => _t('Show Result', 'ප්‍රතිඵලය');
  String get cancel => _t('Cancel', 'අවලංගු');

  String get restartDialogTitle => _t('Restart Match?', 'තරඟය නැවත අරඹන්නද?');
  String get restartDialogBody => _t(
        'Your current board progress will be reset for a fresh game.',
        'දැනට පවතින තරඟය මකා අලුත් තරඟයක් ආරම්භ වේ.',
      );
  String get leaveDialogTitle => _t('Leave Match?', 'තරඟයෙන් ඉවත් වන්නද?');
  String get leaveDialogBody => _t(
        'Return to the Main Menu? Current match progress will not be saved.',
        'ප්‍රධාන මෙනුවට යන්නද? වත්මන් තරඟය සුරැකෙන්නේ නැත.',
      );
  String get keepPlaying => _t('Keep Playing', 'දිගටම ක්‍රීඩා කරන්න');
  String get mainMenu => _t('Main Menu', 'ප්‍රධාන මෙනුව');

  // --- Game Over Dialog ---
  String get victory => _t('Victory!', 'ජයග්‍රහණය!');
  String get matchDrawn => _t('Match Drawn', 'තරඟය සමයි');
  String get aiWins => _t('AI Wins', 'පරිගණකය දිනුවා');
  String get winnerYou => _t('Winner: You (Light)', 'ජයග්‍රාහකයා: ඔබ');
  String get resultDraw => _t('Result: Draw', 'ප්‍රතිඵලය: සමයි');
  String winnerAi(AiDifficulty diff) => _t(
        'Winner: Computer (${difficultyTitle(diff)})',
        'ජයග්‍රාහකයා: පරිගණකය (${difficultyTitle(diff)})',
      );
  String get youCaptured => _t('You Captured', 'ඔබ කැපූ');
  String get aiCaptured => _t('AI Captured', 'AI කැපූ');
  String get totalMoves => _t('Total Moves', 'මුළු පියවර');
  String get playAgain => _t('Play Again', 'නැවත ක්‍රීඩා කරන්න');
  String get backToMainMenu => _t('Back to Main Menu', 'ප්‍රධාන මෙනුවට');
  String get reviewFinalBoard => _t('Review Final Board', 'අවසන් පුවරුව බලන්න');

  String endReasonDescription(GameEndReason reason) {
    switch (reason) {
      case GameEndReason.none:
        return '';
      case GameEndReason.allPiecesCaptured:
        return _t(
          'All opponent pieces were captured.',
          'ප්‍රතිවාදියාගේ සියලු ඉත්තන් කපා අවසන් විය.',
        );
      case GameEndReason.noLegalMoves:
        return _t(
          'No legal moves remaining.',
          'වලංගු පියවර කිසිවක් ඉතිරිව නැත.',
        );
      case GameEndReason.threefoldRepetition:
        return _t(
          'Draw by threefold position repetition.',
          'එකම පිහිටීම තෙවරක් නැවත සිදුවීම නිසා තරඟය සම විය.',
        );
      case GameEndReason.kingOnlyMoveLimit:
        return _t(
          'Draw after 40 king-only moves without a capture.',
          'කැපීමක් නොමැතිව රජ පියවර 40 කට පසු තරඟය සම විය.',
        );
    }
  }

  // --- Settings ---
  String get languageSection => _t('Language', 'භාෂාව');
  String get languageSubtitle => _t(
        'Switch interface between English and Sinhala',
        'ඉංග්‍රීසි සහ සිංහල අතර භාෂාව මාරු කරන්න',
      );
  String get boardThemeSection => _t('Board Theme', 'පුවරු තේමාව');
  String get appearanceAndGameplay =>
      _t('Appearance & Gameplay', 'පෙනුම සහ ක්‍රීඩා නීති');
  String get darkAppTheme => _t('Dark App Theme', 'අඳුරු තේමාව');
  String get darkAppThemeSub =>
      _t('Switch between dark and light UI', 'අඳුරු සහ ආලෝක තේමා අතර මාරු කරන්න');
  String get mandatoryCaptureTitle =>
      _t('Mandatory Capture (Daam Rule)', 'අනිවාර්ය කැපීමේ නීතිය');
  String get mandatoryCaptureSub => _t(
        'Force jumping when a capture is available (applies on next new game)',
        'කැපීමක් ඇති විට එය අනිවාර්ය කරයි (මීළඟ නව තරඟයට බලපායි)',
      );
  String get moveHintsTitle =>
      _t('Mandatory Capture & Move Hints', 'පියවර ඉඟි පෙන්වන්න');
  String get moveHintsSub => _t(
        'Highlight pieces with forced captures on your turn',
        'අනිවාර්ය කැපීම් ඇති ඉත්තන් පුවරුවේ ලකුණු කරයි',
      );
  String get boardCoordsTitle => _t('Board Coordinates', 'පුවරු අංක සහ අකුරු');
  String get boardCoordsSub =>
      _t('Show A–L and 1–12 labels on frame', 'පුවරු රාමුවේ A–L සහ 1–12 පෙන්වන්න');
  String get audioAndFeedback => _t('Audio & Feedback', 'ශබ්ද සහ ස්පර්ශ');
  String get soundEffectsTitle => _t('Sound Effects', 'ශබ්ද ප්‍රයෝග');
  String get soundEffectsSub => _t(
        'Wooden piece taps, capture knocks & victory chimes',
        'ලී ඉත්තන්ගේ ශබ්ද සහ ජයග්‍රාහී නාද',
      );
  String get hapticsTitle => _t('Haptic Feedback', 'කම්පන ප්‍රතිචාරය');
  String get hapticsSub =>
      _t('Subtle vibration on moves & captures', 'පියවර සහ කැපීම් වලදී සුළු කම්පනය');
  String get savedScoresSection => _t('Saved Scores', 'සුරැකි ලකුණු');
  String get resetScoresTitle =>
      _t('Reset Best Scores & Statistics', 'සියලු ලකුණු සහ වාර්තා මකන්න');
  String get resetScoresSub =>
      _t('Clear saved wins, streaks & records', 'සුරැකි ජයග්‍රහණ සහ වාර්තා මකා දමයි');
  String get resetScoresDialogTitle =>
      _t('Reset All Scores?', 'සියලු ලකුණු මකන්නද?');
  String get resetScoresDialogBody => _t(
        'This will permanently clear your wins, losses, streaks, and fastest victory records across all difficulties.',
        'සියලු අපහසුතා මට්ටම් වල ජයග්‍රහණ, පරාජයන් සහ වාර්තා ස්ථිරවම මැකී යනු ඇත.',
      );
  String get reset => _t('Reset', 'මකන්න');
  String get scoresResetSnack => _t(
        'Best scores and statistics reset.',
        'සියලු ලකුණු සහ වාර්තා මකා දමන ලදී.',
      );

  // --- Best Scores Screen ---
  String get games => _t('Games', 'තරඟ');
  String get totalWins => _t('Total Wins', 'මුළු ජය');
  String get bestStreak => _t('Best Streak', 'හොඳම පෙළ');
  String aiTierLabel(AiDifficulty diff) =>
      _t('${difficultyTitle(diff)} AI', '${difficultyTitle(diff)} AI');
  String winRateBadge(double rate) =>
      _t('Win ${rate.toStringAsFixed(0)}%', 'ජය ${rate.toStringAsFixed(0)}%');
  String get wins => _t('Wins', 'ජය');
  String get losses => _t('Losses', 'පරාජ');
  String get draws => _t('Draws', 'සම');
  String get streak => _t('Streak', 'පෙළ');
  String fastestWin(int? moves) => moves != null
      ? _t('Fastest Win: $moves moves', 'වේගවත්ම ජය: පියවර $moves')
      : _t('Fastest Win: —', 'වේගවත්ම ජය: —');
  String bestCaptures(int count) =>
      _t('Best Captures: $count', 'වැඩිම කැපීම්: $count');

  // --- How to Play Screen ---
  String get howToPlayTitle => _t('How to Play Daam', 'දාම් ක්‍රීඩා කරන ආකාරය');

  List<(String, String)> get ruleSections => [
        (
          _t('1. Board & Setup (12×12)', '1. පුවරුව සහ සැකසුම (12×12)'),
          _t(
            'Played on a 12×12 checkered board with 30 pieces per player placed on the white spaces in the first five ranks on each player\'s side. '
                'You move first from the bottom side of the board.',
            '12×12 කොටු පුවරුවක සුදු කොටු මත එක් ක්‍රීඩකයෙකුට ඉත්තන් 30 බැගින් පළමු පේළි 5 හි තබා ක්‍රීඩා කරයි. '
                'ඔබ පුවරුවේ පහළ පැත්තේ සිට පළමු පියවර ආරම්භ කරයි.',
          ),
        ),
        (
          _t('2. Regular Piece Movement', '2. සාමාන්‍ය ඉත්තන්ගේ ගමන'),
          _t(
            'Regular pieces move one white square diagonally forward onto an adjacent empty space. '
                'Regular pieces cannot move backward (only crowned Kings can move in all four diagonal directions).',
            'සාමාන්‍ය ඉත්තෙකුට විකර්ණ ලෙස ඉදිරියට හිස් සුදු කොටුවකට එක් පියවරක් පමණක් යා හැක. '
                'සාමාන්‍ය ඉත්තන්ට පසුපසට යා නොහැක (දාම් රජුන්ට පමණක් දිශා හතරටම ගමන් කළ හැක).',
          ),
        ),
        (
          _t('3. Capturing & Multiple Hops', '3. ඉත්තන් කැපීම සහ බහු පැනීම්'),
          _t(
            'Opponent pieces are captured by hopping diagonally over them into the empty white space beyond. '
                'Multiple hops by one piece are allowed in a single turn whenever further jumps are possible. '
                '(Optional: you can enable Mandatory Capture in Settings for forced-jump variants.)',
            'ප්‍රතිවාදී ඉත්තෙකු උඩින් විකර්ණ ලෙස පිටුපස හිස් සුදු කොටුවට පැනීමෙන් එම ඉත්තා කැපිය හැක. '
                'එක් වාරයකදී එකම ඉත්තාගෙන් කැපීම් කිහිපයක් (බහු පැනීම්) කිරීමට හැකි නම් එය අවසර ඇත. '
                '(සැකසුම් වලින් අනිවාර්ය කැපීමේ නීතිය ක්‍රියාත්මක කළ හැක.)',
          ),
        ),
        (
          _t('4. Crowning a King (Dama)', '4. දාම් රජෙකු (දාමා) වීම'),
          _t(
            'When a regular piece reaches the opposite edge of the board from where it started, it becomes a King (Dama).\n\n'
                'Kings may move diagonally any number of open spaces in any direction. '
                'They may not hop over friendly pieces, nor hop over opponent pieces except to capture them.',
            'සාමාන්‍ය ඉත්තෙකු ප්‍රතිවාදියාගේ අවසන් පේළියට ළඟා වූ විට දාම් රජෙකු (දාමා) බවට පත්වේ.\n\n'
                'දාම් රජෙකුට ඕනෑම විකර්ණ දිශාවකට හිස් කොටු ඕනෑම ගණනක් ගමන් කළ හැක. '
                'තමන්ගේ ඉත්තන් උඩින් හෝ කැපීමකින් තොරව ප්‍රතිවාදී ඉත්තන් උඩින් පැනිය නොහැක.',
          ),
        ),
        (
          _t('5. King Captures & Edge Rebound', '5. රජුගේ කැපීම් සහ දාර හැරීම'),
          _t(
            'A King captures proceeding along its diagonal in one direction as long as the space beyond the opponent piece is empty.\n\n'
                'Multiple captures for a King can only be made along the SAME diagonal — EXCEPT when a capture brings the King to an edge of the board, '
                'where it may continue capturing along the next available diagonal if possible.',
            'දාම් රජෙකු තම විකර්ණය ඔස්සේ එක් දිශාවකට ගොස් ප්‍රතිවාදී ඉත්තාට පසුව හිස් කොටුවක් ඇත්නම් කැපිය හැක.\n\n'
                'රජුගේ බහු කැපීම් කළ හැක්කේ එම විකර්ණය ඔස්සේ පමණි — නමුත් කැපීමකින් රජු පුවරුවේ දාරයකට පැමිණියහොත්, '
                'හැකි නම් ඊළඟ ලබා ගත හැකි විකර්ණය ඔස්සේ තවදුරටත් කැපීමට හැකිය.',
          ),
        ),
        (
          _t('6. Winning the Game', '6. තරඟය ජයග්‍රහණය කිරීම'),
          _t(
            'The player who captures all of the opponent\'s pieces (or leaves the opponent with no legal moves) wins!',
            'ප්‍රතිවාදියාගේ සියලුම ඉත්තන් කපා දමන (හෝ ප්‍රතිවාදියාට වලංගු පියවරක් නැති කරන) ක්‍රීඩකයා ජයග්‍රහණය කරයි!',
          ),
        ),
      ];

  // --- First-Launch Guidelines (Onboarding) ---
  String get guidelinesHeader => _t('GAME GUIDELINES', 'ක්‍රීඩා මාර්ගෝපදේශ');
  String get skip => _t('Skip', 'මඟහරින්න');
  String get next => _t('Next', 'ඊළඟ');
  String get startPlaying => _t('Start Playing', 'ක්‍රීඩාව අරඹන්න');

  String stepBadge(int step, int total) =>
      _t('STEP $step OF $total', 'පියවර $step / $total');

  List<(String, String, String)> get onboardingSlides => [
        (
          _t('12×12 Board & White Spaces', '12×12 පුවරුව සහ සුදු කොටු'),
          _t(
            'Traditional Sri Lankan Daam is played on a 12×12 checkered board.\n\n'
                'Each player starts with 30 pieces placed on the white spaces across their first 5 ranks. You play from the bottom and move first.',
            'සාම්ප්‍රදායික ශ්‍රී ලාංකික දාම් ක්‍රීඩාව 12×12 පුවරුවක ක්‍රීඩා කරයි.\n\n'
                'එක් ක්‍රීඩකයෙකුට ඉත්තන් 30 බැගින් පළමු පේළි 5 හි සුදු කොටු මත තබයි. ඔබ පහළින් පළමු පියවර තබයි.',
          ),
          _t(
            'Tap any of your pieces to highlight legal diagonal moves.',
            'වලංගු විකර්ණ පියවර බැලීමට ඔබේ ඉත්තෙකු ස්පර්ශ කරන්න.',
          ),
        ),
        (
          _t('Forward Moves & Multi-Hops', 'ඉදිරි පියවර සහ බහු කැපීම්'),
          _t(
            'Regular pieces move one white space diagonally forward onto an empty square.\n\n'
                'Capture opponent pieces by hopping diagonally over them into an open space beyond. Multiple hops in a single turn are allowed whenever available.',
            'සාමාන්‍ය ඉත්තන් විකර්ණ ලෙස ඉදිරියට එක් හිස් සුදු කොටුවකට ගමන් කරයි.\n\n'
                'ප්‍රතිවාදී ඉත්තෙකු උඩින් පැන කැපිය හැකි අතර හැකි විට එක් වාරයකදී බහු පැනීම් කළ හැක.',
          ),
          _t(
            'Orange rings mark capture landing spots and jump paths.',
            'තැඹිලි වළලු මගින් කැපීම් කළ හැකි කොටු පෙන්වයි.',
          ),
        ),
        (
          _t('Flying Kings & Edge Rebound', 'දාම් රජුන් සහ දාර හැරීම'),
          _t(
            'Reach the opposite edge of the board to crown a King (Dama). Kings glide any number of empty squares diagonally.\n\n'
                'King multi-captures continue along the same diagonal — except when a capture reaches a board edge, where it can rebound along the next diagonal!',
            'ප්‍රතිවාදී අවසන් පේළියට ළඟා වී දාම් රජෙකු වන්න. රජෙකුට හිස් කොටු ඕනෑම ගණනක් විකර්ණ ලෙස යා හැක.\n\n'
                'රජුගේ බහු කැපීම් එම විකර්ණයේම පමණි — නමුත් පුවරු දාරයකට පැමිණියහොත් ඊළඟ විකර්ණයට හැරී කැපිය හැක!',
          ),
          _t(
            'Capture all opponent pieces to win the match.',
            'ප්‍රතිවාදියාගේ සියලු ඉත්තන් කපා තරඟය ජය ගන්න.',
          ),
        ),
        (
          _t('Offline AI & Custom Themes', 'නොබැඳි AI සහ පුවරු තේමා'),
          _t(
            'Challenge Easy, Medium (Minimax), or Hard (Alpha-Beta) AI anytime with zero internet required.\n\n'
                'Switch between 3 premium board themes, toggle sound or Mandatory Capture rules in Settings, and track your Best Scores.',
            'අන්තර්ජාලය නොමැතිව ඕනෑම වේලාවක පහසු, මධ්‍යම හෝ අපහසු AI සමඟ ක්‍රීඩා කරන්න.\n\n'
                'පුවරු තේමා 3 ක් අතර මාරු වන්න, ශබ්ද හා නීති සැකසුම් වෙනස් කරන්න, හොඳම ලකුණු සුරකින්න.',
          ),
          _t(
            'You can revisit these rules anytime from "How to Play".',
            '"ක්‍රීඩා නීති" මගින් ඕනෑම වේලාවක නීති බැලිය හැක.',
          ),
        ),
      ];

  // --- Online Multiplayer ---
  String get onlineLobbyTitle =>
      _t('Online Multiplayer', 'ඔන්ලයින් බහු-ක්‍රීඩක');
  String get playerNameLabel => _t('Your Name', 'ඔබේ නම');
  String get playerNameHint =>
      _t('Enter display name (e.g. Kasun)', 'ඔබේ නම ඇතුළත් කරන්න');
  String get defaultPlayerName => _t('Player', 'ක්‍රීඩකයා');
  String get opponentFallback => _t('Opponent', 'ප්‍රතිවාදියා');
  String get quickMatchTitle => _t('Quick Match', 'ක්ෂණික තරඟය');
  String get quickMatchDescription => _t(
        'Automatically match with another player online',
        'අන්තර්ජාලයේ සිටින වෙනත් ක්‍රීඩකයෙකු සමඟ සම්බන්ධ වන්න',
      );
  String get findMatch => _t('Find Opponent', 'ප්‍රතිවාදියෙකු සොයන්න');
  String get searchingOpponent =>
      _t('Searching for an opponent...', 'ප්‍රතිවාදියෙකු සොයමින්...');
  String get createRoomTitle => _t('Create Room', 'කාමරයක් සාදන්න');
  String get createRoomDescription => _t(
        'Generate a 6-digit code and invite a friend',
        'අංක 6 ක කේතයක් සාදා මිතුරෙකුට ආරාධනා කරන්න',
      );
  String get joinRoomTitle => _t('Join Room', 'කාමරයකට එක්වන්න');
  String get joinRoomDescription => _t(
        'Enter your friend\'s 6-digit room code',
        'මිතුරාගේ අංක 6 ක කාමර කේතය ඇතුළත් කරන්න',
      );
  String get roomCodeHint => _t('6-digit room code', 'අංක 6 ක කේතය');
  String get join => _t('Join', 'එක්වන්න');
  String get waitingForOpponent =>
      _t('Waiting for opponent to join...', 'ප්‍රතිවාදියා එක්වන තුරු රැඳී සිටින්න...');
  String get shareRoomCodeHint => _t(
        'Share this room code with your friend:',
        'මෙම කේතය ඔබේ මිතුරා සමඟ බෙදාගන්න:',
      );
  String get copyCode => _t('Copy Code', 'කේතය පිටපත් කරන්න');
  String get codeCopied => _t('Room code copied!', 'කාමර කේතය පිටපත් විය!');
  String get cancelWaiting => _t('Cancel', 'අවලංගු කරන්න');
  String get rejoinActiveMatch =>
      _t('Rejoin Active Match', 'පවතින තරඟයට නැවත එක්වන්න');
  String rejoinRoomSubtitle(String code) =>
      _t('Room #$code is still in progress', 'කාමර #$code තවමත් ක්‍රියාත්මකයි');
  String get firebaseSetupTitle =>
      _t('Firebase Setup Required', 'Firebase සැකසුම අවශ්‍යයි');
  String get firebaseSetupBody => _t(
        'Connect your Firebase project (Realtime Database + Anonymous Auth) by running "flutterfire configure" or adding google-services.json / GoogleService-Info.plist to enable live online matches.',
        'ඔන්ලයින් තරඟ සක්‍රිය කිරීමට Firebase ව්‍යාපෘතියක් (Realtime Database + Anonymous Auth) සම්බන්ධ කරන්න.',
      );

  String roomHeader(String code) => _t('ROOM #$code', 'කාමරය #$code');
  String moveCountLabel(int moves) => _t('Move $moves', 'පියවර $moves');
  String turnTimerBadge(int seconds) => '${seconds}s';
  String get opponentTurn => _t('Opponent\'s Turn', 'ප්‍රතිවාදී වාරය');
  String get opponentOnline => _t('Online', 'සබැඳි');
  String get opponentReconnecting => _t('Reconnecting...', 'නැවත සම්බන්ධ වෙමින්...');
  String get opponentWins => _t('Opponent Wins', 'ප්‍රතිවාදියා දිනුවා');
  String winnerOnline(String name) => _t('Winner: $name', 'ජයග්‍රාහකයා: $name');
  String get opponentCaptured => _t('Opponent Captured', 'ප්‍රතිවාදියා කැපූ');
  String get resign => _t('Resign', 'පරාජය පිළිගන්න');
  String get resignDialogTitle => _t('Resign Match?', 'තරඟයෙන් පරාජය පිළිගන්නද?');
  String get resignDialogBody => _t(
        'Your opponent will be declared the winner of this online match.',
        'මෙම ඔන්ලයින් තරඟයේ ජයග්‍රාහකයා ලෙස ඔබේ ප්‍රතිවාදියා නම් කෙරේ.',
      );
  String get leaveOnlineDialogBody => _t(
        'Leave the board? You can rejoin from the Online Lobby while the match is still active.',
        'පුවරුවෙන් ඉවත් වන්නද? තරඟය ක්‍රියාත්මකව පවතින තුරු ඔන්ලයින් ලොබියෙන් නැවත එක්විය හැක.',
      );
  String get backToLobby => _t('Back to Online Lobby', 'ඔන්ලයින් ලොබියට');
  String get newOnlineMatch => _t('New Online Match', 'නව ඔන්ලයින් තරඟයක්');
  String get sendingMove => _t('Syncing move...', 'පියවර සමමුහුර්ත වෙමින්...');

  String onlineEndReasonDescription(OnlineEndReason reason) {
    switch (reason) {
      case OnlineEndReason.none:
        return '';
      case OnlineEndReason.allPiecesCaptured:
        return endReasonDescription(GameEndReason.allPiecesCaptured);
      case OnlineEndReason.noLegalMoves:
        return endReasonDescription(GameEndReason.noLegalMoves);
      case OnlineEndReason.threefoldRepetition:
        return endReasonDescription(GameEndReason.threefoldRepetition);
      case OnlineEndReason.kingOnlyMoveLimit:
        return endReasonDescription(GameEndReason.kingOnlyMoveLimit);
      case OnlineEndReason.resigned:
        return _t('Match ended by resignation.', 'පරාජය පිළිගැනීමෙන් තරඟය අවසන් විය.');
      case OnlineEndReason.timeout:
        return _t('Turn timer expired.', 'වාර කාලය අවසන් විය.');
      case OnlineEndReason.abandoned:
        return _t('Opponent left the match.', 'ප්‍රතිවාදියා තරඟයෙන් ඉවත් විය.');
    }
  }

  String onlineErrorMessage(OnlineMatchErrorCode code) {
    switch (code) {
      case OnlineMatchErrorCode.notConfigured:
        return firebaseSetupBody;
      case OnlineMatchErrorCode.authFailed:
        return _t(
          'Anonymous sign-in failed. Enable Anonymous Auth in Firebase Console.',
          'පිවිසුම අසාර්ථකයි. Firebase හි Anonymous Auth සක්‍රිය කරන්න.',
        );
      case OnlineMatchErrorCode.roomNotFound:
        return _t(
          'Room not found. Please double-check the 6-digit code.',
          'කාමරය හමු නොවීය. අංක 6 ක කේතය නිවැරදිදැයි පරීක්ෂා කරන්න.',
        );
      case OnlineMatchErrorCode.roomFull:
        return _t(
          'This room already has two players.',
          'මෙම කාමරයේ දැනටමත් ක්‍රීඩකයන් දෙදෙනෙකු සිටී.',
        );
      case OnlineMatchErrorCode.roomAlreadyFinished:
        return _t(
          'This match has already ended.',
          'මෙම තරඟය දැනටමත් අවසන් වී ඇත.',
        );
      case OnlineMatchErrorCode.notYourTurn:
        return _t(
          'Please wait for your turn.',
          'කරුණාකර ඔබේ වාරය එනතුරු රැඳී සිටින්න.',
        );
      case OnlineMatchErrorCode.networkError:
        return _t(
          'Network error. Please check your internet connection and try again.',
          'ජාල දෝෂයකි. අන්තර්ජාල සම්බන්ධතාවය පරීක්ෂා කර නැවත උත්සාහ කරන්න.',
        );
    }
  }
}
