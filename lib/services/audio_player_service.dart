import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart'; // 1. Wichtiger Import für die Hintergrund-Metadaten

/// Singleton service that wraps just_audio's [AudioPlayer].
class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  AudioPlayerService._internal();

  final AudioPlayer _player = AudioPlayer();

  AudioPlayer get player => _player;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<Duration> get positionStream => _player.positionStream;
  bool get playing => _player.playing;

  // 2. Methode erweitert um die für Android zwingend erforderlichen Metadaten
  Future<void> play(
    String url, {
    required String id,
    required String title,
    String? logoUrl,
  }) async {
    try {
      if (_player.playing) {
        await _player.stop();
      }

      // 3. Wir verpacken die URL zusammen mit dem MediaItem in eine AudioSource
      final source = AudioSource.uri(
        Uri.parse(url),
        tag: MediaItem(
          id: id, // Eindeutige ID (z.B. die Stations-ID)
          album: "Suisse Radio",
          title: title, // Erscheint auf dem Sperrbildschirm
          artUri: logoUrl != null && logoUrl.isNotEmpty
              ? Uri.parse(logoUrl)
              : null, // Optionales Stationslogo
        ),
      );

      // 4. Statt setUrl nutzen wir nun setAudioSource
      await _player.setAudioSource(source);
      await _player.play();
    } catch (e) {
      // Stream URL might be temporarily unavailable
      rethrow;
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> resume() async {
    await _player.play();
  }

  Future<void> stop() async {
    await _player.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
