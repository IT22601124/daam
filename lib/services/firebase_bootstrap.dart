import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Safe Firebase initializer that allows the app to remain 100% functional
/// offline (for AI play) even if Firebase platform config files
/// (`google-services.json` / `GoogleService-Info.plist` / `firebase_options.dart`)
/// have not been attached yet.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool _initialized = false;
  static String? _lastError;

  static bool get isReady => _initialized && Firebase.apps.isNotEmpty;
  static String? get lastError => _lastError;

  /// Attempts to initialize the default Firebase app.
  ///
  /// When you run `flutterfire configure`, pass `DefaultFirebaseOptions.currentPlatform`
  /// into [options] (or leave null on Android/iOS when native config files are present).
  static Future<bool> initializeSafe({FirebaseOptions? options}) async {
    if (Firebase.apps.isNotEmpty) {
      _initialized = true;
      _lastError = null;
      return true;
    }

    try {
      await Firebase.initializeApp(options: options);
      _initialized = true;
      _lastError = null;
      return true;
    } catch (e) {
      _initialized = false;
      _lastError = e.toString();
      debugPrint('Firebase not initialized (offline mode only): $e');
      return false;
    }
  }
}
