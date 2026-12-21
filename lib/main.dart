import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'firebase_options.dart';
import 'services/firebase_bootstrap.dart';
import 'services/sound_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep status bar clean and modern on Android
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ),
  );

  final storageService = await StorageService.init();
  final soundService = SoundService();
  await FirebaseBootstrap.initializeSafe(
    options: DefaultFirebaseOptions.currentPlatformOrNull,
  );

  runApp(
    DaamApp(
      storageService: storageService,
      soundService: soundService,
    ),
  );
}
