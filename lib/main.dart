import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:just_audio_background/just_audio_background.dart'; // Fehlender Import hinzugefügt

import 'providers/radio_provider.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

// 1. Das "async" hier ist zwingend erforderlich für das "await"
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Jetzt funktioniert das await korrekt und blockiert nicht den App-Start

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.robert.hofer.suisse_radio.channel.audio',
    androidNotificationChannelName: 'Suisse Radio Playback',
    androidNotificationOngoing: true,
  );

  // Lock to portrait for a native radio-app feel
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

  runApp(const SuisseRadioApp());
}

class SuisseRadioApp extends StatelessWidget {
  const SuisseRadioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RadioProvider(),
      child: MaterialApp(
        title: 'Suisse Radio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        home: const HomeScreen(),
      ),
    );
  }
}
