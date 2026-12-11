import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

/// Singleton service that wraps just_audio's [AudioPlayer] and connects the
/// native [AndroidEqualizer] DSP pipeline on Android devices.
class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;

  late final AudioPlayer _player;
  AndroidEqualizer? _androidEqualizer;

  AudioPlayerService._internal() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _androidEqualizer = AndroidEqualizer();
      _player = AudioPlayer(
        audioPipeline: AudioPipeline(androidAudioEffects: [_androidEqualizer!]),
      );
    } else {
      _player = AudioPlayer();
    }
  }

  AudioPlayer get player => _player;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<double> get volumeStream => _player.volumeStream;
  Stream<IcyMetadata?> get icyMetadataStream => _player.icyMetadataStream;
  bool get playing => _player.playing;
  double get volume => _player.volume;
  bool get hasHardwareEqualizer => _androidEqualizer != null;

  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0));
  }

  /// Enables or disables the native Android DSP equalizer when supported.
  Future<void> setEqualizerEnabled(bool enabled) async {
    final eq = _androidEqualizer;
    if (eq == null) return;
    try {
      await eq.setEnabled(enabled);
    } catch (_) {
      // Gracefully ignore when no audio session is active yet
    }
  }

  /// Applies the 5-band gain values (in dB) to the native Android DSP equalizer.
  Future<void> setEqualizerBandGains(List<double> gainsDb) async {
    final eq = _androidEqualizer;
    if (eq == null) return;
    try {
      final params = await eq.parameters;
      final hwBands = params.bands;
      if (hwBands.isEmpty) return;

      for (int i = 0; i < hwBands.length; i++) {
        final sourceIndex = (i * gainsDb.length ~/ hwBands.length)
            .clamp(0, gainsDb.length - 1);
        final targetGain = gainsDb[sourceIndex].clamp(
          params.minDecibels,
          params.maxDecibels,
        );
        await hwBands[i].setGain(targetGain);
      }
    } catch (_) {
      // Gracefully ignore if DSP parameters are unavailable
    }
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
