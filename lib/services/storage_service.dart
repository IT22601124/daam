import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/difficulty.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/game_constants.dart';

/// Persisted statistics and best scores for a single AI difficulty level.
class DifficultyStats {
  const DifficultyStats({
    this.gamesPlayed = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.fewestMovesToWin,
    this.mostCapturesInGame = 0,
  });

  final int gamesPlayed;
  final int wins;
  final int losses;
  final int draws;
  final int currentStreak;
  final int bestStreak;
  final int? fewestMovesToWin;
  final int mostCapturesInGame;

  double get winRate => gamesPlayed == 0 ? 0.0 : (wins / gamesPlayed) * 100.0;

  Map<String, dynamic> toJson() => {
        'gamesPlayed': gamesPlayed,
        'wins': wins,
        'losses': losses,
        'draws': draws,
        'currentStreak': currentStreak,
        'bestStreak': bestStreak,
        'fewestMovesToWin': fewestMovesToWin,
        'mostCapturesInGame': mostCapturesInGame,
      };

  factory DifficultyStats.fromJson(Map<String, dynamic> json) {
    return DifficultyStats(
      gamesPlayed: json['gamesPlayed'] as int? ?? 0,
      wins: json['wins'] as int? ?? 0,
      losses: json['losses'] as int? ?? 0,
      draws: json['draws'] as int? ?? 0,
      currentStreak: json['currentStreak'] as int? ?? 0,
      bestStreak: json['bestStreak'] as int? ?? 0,
      fewestMovesToWin: json['fewestMovesToWin'] as int?,
      mostCapturesInGame: json['mostCapturesInGame'] as int? ?? 0,
    );
  }
}

/// Offline persistence layer backed by [SharedPreferences].
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // --- Preferences ---

  bool get soundEnabled =>
      _prefs.getBool(GameConstants.keySoundEnabled) ?? true;
  Future<void> setSoundEnabled(bool value) =>
      _prefs.setBool(GameConstants.keySoundEnabled, value);

  bool get hapticsEnabled =>
      _prefs.getBool(GameConstants.keyHapticsEnabled) ?? true;
  Future<void> setHapticsEnabled(bool value) =>
      _prefs.setBool(GameConstants.keyHapticsEnabled, value);

  bool get showHints => _prefs.getBool(GameConstants.keyShowHints) ?? true;
  Future<void> setShowHints(bool value) =>
      _prefs.setBool(GameConstants.keyShowHints, value);

  bool get mandatoryCapture =>
      _prefs.getBool(GameConstants.keyMandatoryCapture) ?? false;
  Future<void> setMandatoryCapture(bool value) =>
      _prefs.setBool(GameConstants.keyMandatoryCapture, value);

  bool get showCoordinates =>
      _prefs.getBool(GameConstants.keyShowCoordinates) ?? true;
  Future<void> setShowCoordinates(bool value) =>
      _prefs.setBool(GameConstants.keyShowCoordinates, value);

  bool get darkMode => _prefs.getBool(GameConstants.keyDarkMode) ?? true;
  Future<void> setDarkMode(bool value) =>
      _prefs.setBool(GameConstants.keyDarkMode, value);

  BoardThemeType get boardTheme =>
      BoardThemeTypeX.fromId(_prefs.getString(GameConstants.keyBoardTheme));
  Future<void> setBoardTheme(BoardThemeType theme) =>
      _prefs.setString(GameConstants.keyBoardTheme, theme.id);

  AppLanguage get language =>
      AppLanguageX.fromCode(_prefs.getString(GameConstants.keyLanguage));
  Future<void> setLanguage(AppLanguage language) =>
      _prefs.setString(GameConstants.keyLanguage, language.code);

  AiDifficulty get lastDifficulty =>
      AiDifficultyX.fromId(_prefs.getString(GameConstants.keyLastDifficulty));
  Future<void> setLastDifficulty(AiDifficulty difficulty) =>
      _prefs.setString(GameConstants.keyLastDifficulty, difficulty.id);

  bool get hasSeenGuidelines =>
      _prefs.getBool(GameConstants.keyHasSeenGuidelines) ?? false;
  Future<void> setHasSeenGuidelines(bool value) =>
      _prefs.setBool(GameConstants.keyHasSeenGuidelines, value);

  String get playerName =>
      _prefs.getString(GameConstants.keyPlayerName) ?? '';
  Future<void> setPlayerName(String value) =>
      _prefs.setString(GameConstants.keyPlayerName, value.trim());

  String? get activeOnlineRoom {
    final code = _prefs.getString(GameConstants.keyActiveOnlineRoom);
    return (code == null || code.isEmpty) ? null : code;
  }

  Future<void> setActiveOnlineRoom(String? roomCode) {
    if (roomCode == null || roomCode.isEmpty) {
      return _prefs.remove(GameConstants.keyActiveOnlineRoom);
    }
    return _prefs.setString(GameConstants.keyActiveOnlineRoom, roomCode);
  }

  // --- Best Scores & Match Statistics ---

  DifficultyStats getStats(AiDifficulty difficulty) {
    final raw = _prefs.getString('${GameConstants.keyStatsPrefix}${difficulty.id}');
    if (raw == null || raw.isEmpty) {
      return const DifficultyStats();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return DifficultyStats.fromJson(decoded);
    } catch (_) {
      return const DifficultyStats();
    }
  }

  Future<DifficultyStats> recordMatchResult({
    required AiDifficulty difficulty,
    required bool playerWon,
    required bool isDraw,
    required int playerCaptures,
    required int totalMoves,
  }) async {
    final current = getStats(difficulty);
    final nextGames = current.gamesPlayed + 1;
    final nextWins = current.wins + (playerWon ? 1 : 0);
    final nextDraws = current.draws + (isDraw ? 1 : 0);
    final nextLosses = current.losses + (!playerWon && !isDraw ? 1 : 0);
    final nextStreak = playerWon ? current.currentStreak + 1 : 0;
    final nextBestStreak =
        nextStreak > current.bestStreak ? nextStreak : current.bestStreak;

    int? nextFewest = current.fewestMovesToWin;
    if (playerWon && totalMoves > 0) {
      if (nextFewest == null || totalMoves < nextFewest) {
        nextFewest = totalMoves;
      }
    }

    final nextMostCaptures = playerCaptures > current.mostCapturesInGame
        ? playerCaptures
        : current.mostCapturesInGame;

    final updated = DifficultyStats(
      gamesPlayed: nextGames,
      wins: nextWins,
      losses: nextLosses,
      draws: nextDraws,
      currentStreak: nextStreak,
      bestStreak: nextBestStreak,
      fewestMovesToWin: nextFewest,
      mostCapturesInGame: nextMostCaptures,
    );

    await _prefs.setString(
      '${GameConstants.keyStatsPrefix}${difficulty.id}',
      jsonEncode(updated.toJson()),
    );
    return updated;
  }

  Future<void> clearAllStats() async {
    for (final difficulty in AiDifficulty.values) {
      await _prefs.remove('${GameConstants.keyStatsPrefix}${difficulty.id}');
    }
  }
}
