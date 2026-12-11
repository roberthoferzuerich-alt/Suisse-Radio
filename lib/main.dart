import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'features/releases/screens/release_screen.dart';
import 'providers/radio_provider.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.robert.hofer.suisse_radio.channel.audio',
      androidNotificationChannelName: 'Suisse Radio Playback',
      androidNotificationOngoing: true,
    );

    // Lock to portrait for a native mobile radio-app feel
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Transparent status bar so the blue AppBar extends seamlessly
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  runApp(const SuisseRadioApp());
}

class SuisseRadioApp extends StatelessWidget {
  const SuisseRadioApp({super.key});

  bool _isReleasesRoute(String? routeName) {
    if (routeName == null) return false;
    final uri = Uri.tryParse(routeName);
    if (uri != null) {
      if (uri.path == '/releases' || uri.path == 'releases') return true;
      if (uri.queryParameters['view']?.toLowerCase() == 'releases') return true;
    }
    if (kIsWeb) {
      final base = Uri.base;
      if (base.queryParameters['view']?.toLowerCase() == 'releases') return true;
      if (base.fragment == '/releases' || base.fragment == 'releases') {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RadioProvider(),
      child: Consumer<RadioProvider>(
        builder: (context, provider, _) {
          return MaterialApp(
            title: 'Suisse Radio',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.theme,
            darkTheme: AppTheme.darkTheme,
            themeMode: provider.themeMode,
            onGenerateInitialRoutes: (initialRoute) {
              if (_isReleasesRoute(initialRoute)) {
                return [
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  MaterialPageRoute(builder: (_) => const ReleaseScreen()),
                ];
              }
              return [
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              ];
            },
            onGenerateRoute: (settings) {
              if (_isReleasesRoute(settings.name)) {
                return MaterialPageRoute(
                  settings: settings,
                  builder: (_) => const ReleaseScreen(),
                );
              }
              return MaterialPageRoute(
                settings: settings,
                builder: (_) => const HomeScreen(),
              );
            },
          );
        },
      ),
    );
  }
}
