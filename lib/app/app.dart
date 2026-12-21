import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import '../providers/online_game_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/home_screen.dart';
import '../screens/splash_screen.dart';
import '../services/online_match_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'app_theme.dart';

/// Root Flutter widget configuring Provider state, themes, and navigation.
class DaamApp extends StatelessWidget {
  const DaamApp({
    super.key,
    required this.storageService,
    required this.soundService,
    this.onlineMatchService,
    this.showSplash = true,
  });

  final StorageService storageService;
  final SoundService soundService;
  final OnlineMatchService? onlineMatchService;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(
            storage: storageService,
            soundService: soundService,
          ),
        ),
        ChangeNotifierProxyProvider<SettingsProvider, GameProvider>(
          create: (context) => GameProvider(
            settings: context.read<SettingsProvider>(),
            soundService: soundService,
          ),
          update: (context, settings, previous) =>
              previous ??
              GameProvider(
                settings: settings,
                soundService: soundService,
              ),
        ),
        ChangeNotifierProxyProvider<SettingsProvider, OnlineGameProvider>(
          create: (context) => OnlineGameProvider(
            settings: context.read<SettingsProvider>(),
            soundService: soundService,
            service: onlineMatchService ?? FirebaseOnlineMatchService(),
          ),
          update: (context, settings, previous) =>
              previous ??
              OnlineGameProvider(
                settings: settings,
                soundService: soundService,
                service: onlineMatchService ?? FirebaseOnlineMatchService(),
              ),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: settings.strings.appMaterialTitle,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
            home: showSplash ? const SplashScreen() : const HomeScreen(),
          );
        },
      ),
    );
  }
}
