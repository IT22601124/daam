/// Static constants for the Sri Lankan Daam game.
class GameConstants {
  GameConstants._();

  static const String appName = 'DAAM';
  static const String appSubtitle = 'Traditional Sri Lankan Board Game';
  static const String sinhalaTitle = 'දාම්';

  // Classic Sri Lankan Daam 12x12 defaults
  static const int defaultBoardSize = 12;
  static const int defaultStartingRows = 5;
  static const int defaultPiecesPerPlayer = 30;
  static const int defaultKingOnlyPliesDrawLimit = 40;
  static const int defaultRepetitionDrawCount = 3;

  // Animation timings (milliseconds)
  static const int pieceStepDurationMs = 210;
  static const int aiThinkingMinDelayMs = 380;

  // SharedPreferences storage keys
  static const String keySoundEnabled = 'daam_sound_enabled';
  static const String keyHapticsEnabled = 'daam_haptics_enabled';
  static const String keyShowHints = 'daam_show_hints';
  static const String keyMandatoryCapture = 'daam_mandatory_capture';
  static const String keyShowCoordinates = 'daam_show_coordinates';
  static const String keyDarkMode = 'daam_dark_mode';
  static const String keyBoardTheme = 'daam_board_theme';
  static const String keyLanguage = 'daam_language';
  static const String keyLastDifficulty = 'daam_last_difficulty';
  static const String keyHasSeenGuidelines = 'daam_has_seen_guidelines';
  static const String keyPlayerName = 'daam_player_name';
  static const String keyActiveOnlineRoom = 'daam_active_online_room';
  static const String keyStatsPrefix = 'daam_stats_';
}
