import 'package:flutter/material.dart';

import '../models/difficulty.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';

/// Manages user preferences, board theme, audio toggles, and saved best scores.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({
    required this._storage,
    required this._soundService,
  }) {
    _load();
  }

  final StorageService _storage;
  final SoundService _soundService;

  late bool _soundEnabled;
  late bool _hapticsEnabled;
  late bool _showHints;
  late bool _mandatoryCapture;
  late bool _showCoordinates;
  late bool _darkMode;
  late BoardThemeType _boardTheme;
  late AppLanguage _language;
  late AiDifficulty _selectedDifficulty;
  late bool _hasSeenGuidelines;
  late String _playerName;
  String? _activeOnlineRoom;
  final Map<AiDifficulty, DifficultyStats> _stats = {};

  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get showHints => _showHints;
  bool get mandatoryCapture => _mandatoryCapture;
  bool get showCoordinates => _showCoordinates;
  bool get darkMode => _darkMode;
  BoardThemeType get boardTheme => _boardTheme;
  BoardPalette get boardPalette => AppColors.boardPalette(_boardTheme);
  AppLanguage get language => _language;
  AppStrings get strings => AppStrings(_language);
  AiDifficulty get selectedDifficulty => _selectedDifficulty;
  bool get hasSeenGuidelines => _hasSeenGuidelines;
  String get playerName => _playerName;
  String? get activeOnlineRoom => _activeOnlineRoom;

  DifficultyStats statsFor(AiDifficulty difficulty) =>
      _stats[difficulty] ?? const DifficultyStats();

  int get totalWins =>
      _stats.values.fold(0, (sum, item) => sum + item.wins);

  int get totalGamesPlayed =>
      _stats.values.fold(0, (sum, item) => sum + item.gamesPlayed);

  int get highestStreak => _stats.values.fold(
        0,
        (best, item) => item.bestStreak > best ? item.bestStreak : best,
      );

  void _load() {
    _soundEnabled = _storage.soundEnabled;
    _hapticsEnabled = _storage.hapticsEnabled;
    _showHints = _storage.showHints;
    _mandatoryCapture = _storage.mandatoryCapture;
    _showCoordinates = _storage.showCoordinates;
    _darkMode = _storage.darkMode;
    _boardTheme = _storage.boardTheme;
    _language = _storage.language;
    _selectedDifficulty = _storage.lastDifficulty;
    _hasSeenGuidelines = _storage.hasSeenGuidelines;
    _playerName = _storage.playerName;
    _activeOnlineRoom = _storage.activeOnlineRoom;

    for (final diff in AiDifficulty.values) {
      _stats[diff] = _storage.getStats(diff);
    }

    _soundService.configure(
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    _soundService.configure(
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
    await _storage.setSoundEnabled(value);
    notifyListeners();
  }

  Future<void> toggleSound() => setSoundEnabled(!_soundEnabled);

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    _soundService.configure(
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
    await _storage.setHapticsEnabled(value);
    notifyListeners();
  }

  Future<void> setShowHints(bool value) async {
    _showHints = value;
    await _storage.setShowHints(value);
    notifyListeners();
  }

  Future<void> setMandatoryCapture(bool value) async {
    _mandatoryCapture = value;
    await _storage.setMandatoryCapture(value);
    notifyListeners();
  }

  Future<void> setShowCoordinates(bool value) async {
    _showCoordinates = value;
    await _storage.setShowCoordinates(value);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    await _storage.setDarkMode(value);
    notifyListeners();
  }

  Future<void> setBoardTheme(BoardThemeType theme) async {
    _boardTheme = theme;
    await _storage.setBoardTheme(theme);
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (_language == language) return;
    _language = language;
    await _storage.setLanguage(language);
    notifyListeners();
  }

  Future<void> setSelectedDifficulty(AiDifficulty difficulty) async {
    _selectedDifficulty = difficulty;
    await _storage.setLastDifficulty(difficulty);
    notifyListeners();
  }

  Future<void> markGuidelinesSeen() async {
    if (_hasSeenGuidelines) return;
    _hasSeenGuidelines = true;
    await _storage.setHasSeenGuidelines(true);
    notifyListeners();
  }

  Future<void> setPlayerName(String name) async {
    final trimmed = name.trim();
    if (_playerName == trimmed) return;
    _playerName = trimmed;
    await _storage.setPlayerName(trimmed);
    notifyListeners();
  }

  Future<void> setActiveOnlineRoom(String? roomCode) async {
    final normalized = (roomCode == null || roomCode.isEmpty) ? null : roomCode;
    if (_activeOnlineRoom == normalized) return;
    _activeOnlineRoom = normalized;
    await _storage.setActiveOnlineRoom(normalized);
    notifyListeners();
  }

  Future<void> recordMatch({
    required AiDifficulty difficulty,
    required bool playerWon,
    required bool isDraw,
    required int playerCaptures,
    required int totalMoves,
  }) async {
    final updated = await _storage.recordMatchResult(
      difficulty: difficulty,
      playerWon: playerWon,
      isDraw: isDraw,
      playerCaptures: playerCaptures,
      totalMoves: totalMoves,
    );
    _stats[difficulty] = updated;
    notifyListeners();
  }

  Future<void> clearStats() async {
    await _storage.clearAllStats();
    for (final diff in AiDifficulty.values) {
      _stats[diff] = const DifficultyStats();
    }
    notifyListeners();
  }
}
