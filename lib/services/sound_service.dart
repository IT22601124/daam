import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Offline sound effects and tactile haptic feedback service.
///
/// All audio calls are guarded so the app stays completely resilient on devices
/// without audio output and during headless widget tests.
class SoundService {
  SoundService({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;

  void configure({required bool soundEnabled, required bool hapticsEnabled}) {
    _soundEnabled = soundEnabled;
    _hapticsEnabled = hapticsEnabled;
  }

  Future<void> playSelect() async {
    if (_hapticsEnabled) {
      _safeHaptic(HapticFeedback.selectionClick);
    }
    await _playAsset('sounds/select.wav', volume: 0.45);
  }

  Future<void> playMove() async {
    if (_hapticsEnabled) {
      _safeHaptic(HapticFeedback.lightImpact);
    }
    await _playAsset('sounds/move.wav', volume: 0.72);
  }

  Future<void> playCapture() async {
    if (_hapticsEnabled) {
      _safeHaptic(HapticFeedback.mediumImpact);
    }
    await _playAsset('sounds/capture.wav', volume: 0.85);
  }

  Future<void> playKingPromotion() async {
    if (_hapticsEnabled) {
      _safeHaptic(HapticFeedback.heavyImpact);
    }
    await _playAsset('sounds/king.wav', volume: 0.85);
  }

  Future<void> playWin() async {
    if (_hapticsEnabled) {
      _safeHaptic(HapticFeedback.heavyImpact);
    }
    await _playAsset('sounds/win.wav', volume: 0.9);
  }

  Future<void> playLose() async {
    if (_hapticsEnabled) {
      _safeHaptic(HapticFeedback.vibrate);
    }
    await _playAsset('sounds/lose.wav', volume: 0.8);
  }

  Future<void> _playAsset(String assetPath, {double volume = 0.8}) async {
    if (!_soundEnabled) return;
    try {
      await _player.stop();
      await _player.setVolume(volume);
      await _player.play(AssetSource(assetPath));
    } catch (_) {
      // Silently ignore platform audio errors in tests or restricted devices.
    }
  }

  void _safeHaptic(Future<void> Function() action) {
    try {
      action();
    } catch (_) {
      // Ignore if haptics are unavailable.
    }
  }

  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (_) {}
  }
}
