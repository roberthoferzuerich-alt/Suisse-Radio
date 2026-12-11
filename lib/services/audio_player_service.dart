import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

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
  Stream<double> get volumeStream => _player.volumeStream;
  Stream<IcyMetadata?> get icyMetadataStream => _player.icyMetadataStream;
  bool get playing => _player.playing;
  double get volume => _player.volume;

  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0));
  }

  /// Plays a stream URL. Uses [MediaItem] metadata on mobile for lockscreen controls
  /// and direct URL loading on Web.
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

      if (kIsWeb) {
        await _player.setUrl(url);
      } else {
        final source = AudioSource.uri(
          Uri.parse(url),
          tag: MediaItem(
            id: id,
            album: 'Suisse Radio',
            title: title,
            artUri: logoUrl != null && logoUrl.isNotEmpty
                ? Uri.parse(logoUrl)
                : null,
          ),
        );
        await _player.setAudioSource(source);
      }
      await _player.play();
    } catch (e) {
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
