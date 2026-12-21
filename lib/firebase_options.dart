import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration options for `daam-b6392` generated from
/// `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`.
///
/// NOTE: If your Firebase Realtime Database was created outside `us-central1`
/// (for example in Singapore `asia-southeast1`), set [databaseUrl] below to the
/// exact URL shown at the top of Firebase Console -> Realtime Database.
class DefaultFirebaseOptions {
  /// Optional explicit Realtime Database URL (e.g.
  /// `'https://daam-b6392-default-rtdb.asia-southeast1.firebasedatabase.app'`).
  /// Leave `null` if your Realtime Database is in the default `us-central1` region.
  static const String? databaseUrl = null;

  static FirebaseOptions? get currentPlatformOrNull {
    if (kIsWeb) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return null;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBrRx4z2l2attSNTVZ71GNqH6ZGBOzQ7W4',
    appId: '1:902521267132:android:d69b7d50d57397a36b41b9',
    messagingSenderId: '902521267132',
    projectId: 'daam-b6392',
    storageBucket: 'daam-b6392.firebasestorage.app',
    databaseURL: databaseUrl,
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAytd4uQBZ8ahkYdk6CwQlK29emwkIi10w',
    appId: '1:902521267132:ios:fc766e4bbb6504036b41b9',
    messagingSenderId: '902521267132',
    projectId: 'daam-b6392',
    storageBucket: 'daam-b6392.firebasestorage.app',
    iosBundleId: 'com.daam.daam',
    databaseURL: databaseUrl,
  );
}
