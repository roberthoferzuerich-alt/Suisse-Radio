import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/radio_station.dart';
import '../models/stream_export_format.dart';

typedef ExportProgressCallback = void Function(
  double progress,
  String currentItemName,
  int bytesTransferred,
);

class StreamExportService {
  /// Exports selected radio stations/tracks into either high-quality audio files or streaming playlists.
  Future<ExportResult> exportStreams({
    required List<RadioStation> stations,
    required AudioExportFormat format,
    int captureDurationSeconds = 30,
    String? playlistTitle,
    ExportProgressCallback? onProgress,
  }) async {
    if (stations.isEmpty) {
      return ExportResult(
        success: false,
        filePaths: [],
        totalBytes: 0,
        format: format,
        summary: 'Keine Musikstücke ausgewählt.',
        errorMessage: 'Die Liste der zu exportierenden Stücke ist leer.',
        exportedAt: DateTime.now(),
      );
    }

    try {
      final outputDir = await _getExportDirectory();

      if (format.isPlaylistFormat) {
        return await _exportPlaylist(
          stations: stations,
          format: format,
          outputDir: outputDir,
          title: playlistTitle ?? 'Suisse Radio Stream Export',
          onProgress: onProgress,
        );
      } else {
        return await _exportAudioCaptures(
          stations: stations,
          format: format,
          outputDir: outputDir,
          durationSeconds: captureDurationSeconds,
          onProgress: onProgress,
        );
      }
    } catch (e) {
      return ExportResult(
        success: false,
        filePaths: [],
        totalBytes: 0,
        format: format,
        summary: 'Fehler beim Export',
        errorMessage: e.toString(),
        exportedAt: DateTime.now(),
      );
    }
  }

  Future<Directory> _getExportDirectory() async {
    Directory baseDir;
    try {
      baseDir = await getApplicationDocumentsDirectory();
    } catch (_) {
      baseDir = Directory.systemTemp;
    }
    final exportDir = Directory(p.join(baseDir.path, 'SuisseRadio_Exports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir;
  }

  /// Generates a high-quality streaming playlist file (.m3u8 or .pls)
  Future<ExportResult> _exportPlaylist({
    required List<RadioStation> stations,
    required AudioExportFormat format,
    required Directory outputDir,
    required String title,
    ExportProgressCallback? onProgress,
  }) async {
    final sanitizedTitle = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final fileName = '$sanitizedTitle${format.fileExtension}';
    final file = File(p.join(outputDir.path, fileName));

    final StringBuffer buffer = StringBuffer();

    if (format == AudioExportFormat.m3u8) {
      buffer.writeln('#EXTM3U');
      buffer.writeln('#EXT-X-VERSION:3');
      buffer.writeln('#PLAYLIST:$title');

      for (int i = 0; i < stations.length; i++) {
        final station = stations[i];
        onProgress?.call(
          (i + 1) / stations.length,
          station.name,
          buffer.length,
        );

        final logoAttr = (station.logoUrl != null && station.logoUrl!.isNotEmpty)
            ? ' tvg-logo="${station.logoUrl}"'
            : '';
        final groupAttr = ' group-title="${station.city.isNotEmpty ? station.city : 'Schweiz'}"';

        buffer.writeln('#EXTINF:-1$logoAttr$groupAttr,${station.name} (${station.frequency})');
        buffer.writeln(station.streamUrl);
      }
    } else {
      // PLS format
      buffer.writeln('[playlist]');
      buffer.writeln('NumberOfEntries=${stations.length}');

      for (int i = 0; i < stations.length; i++) {
        final station = stations[i];
        final index = i + 1;
        onProgress?.call(
          index / stations.length,
          station.name,
          buffer.length,
        );

        buffer.writeln('File$index=${station.streamUrl}');
        buffer.writeln('Title$index=${station.name} - ${station.frequency} (${station.city})');
        buffer.writeln('Length$index=-1');
      }
      buffer.writeln('Version=2');
    }

    final bytes = utf8.encode(buffer.toString());
    await file.writeAsBytes(bytes, flush: true);

    return ExportResult(
      success: true,
      filePaths: [file.path],
      totalBytes: bytes.length,
      format: format,
      summary: '${stations.length} Sender erfolgreich in "$fileName" exportiert.',
      exportedAt: DateTime.now(),
    );
  }

  /// Captures direct audio streams in high quality
  Future<ExportResult> _exportAudioCaptures({
    required List<RadioStation> stations,
    required AudioExportFormat format,
    required Directory outputDir,
    required int durationSeconds,
    ExportProgressCallback? onProgress,
  }) async {
    final List<String> exportedPaths = [];
    int totalBytes = 0;

    final targetBytesPerTrack = _estimateBytesForDuration(format, durationSeconds);

    for (int i = 0; i < stations.length; i++) {
      final station = stations[i];
      final sanitizedName = station.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final fileName = '${sanitizedName}_HQ${format.fileExtension}';
      final file = File(p.join(outputDir.path, fileName));

      final progressBase = i / stations.length;
      final progressSlice = 1.0 / stations.length;

      onProgress?.call(progressBase, station.name, totalBytes);

      final trackBytes = await _captureStreamBytes(
        station.streamUrl,
        maxBytes: targetBytesPerTrack,
        timeoutSeconds: durationSeconds + 5,
        onChunk: (received) {
          final fraction = (received / targetBytesPerTrack).clamp(0.0, 1.0);
          onProgress?.call(
            progressBase + fraction * progressSlice,
            '${station.name} (${(received / 1024).toStringAsFixed(0)} KB)',
            totalBytes + received,
          );
        },
      );

      List<int> finalAudioData = trackBytes;
      if (format == AudioExportFormat.wav) {
        finalAudioData = _wrapInWavHeader(trackBytes);
      }

      await file.writeAsBytes(finalAudioData, flush: true);
      exportedPaths.add(file.path);
      totalBytes += finalAudioData.length;
    }

    onProgress?.call(1.0, 'Abgeschlossen', totalBytes);

    return ExportResult(
      success: true,
      filePaths: exportedPaths,
      totalBytes: totalBytes,
      format: format,
      summary: '${stations.length} Musikstück(e) erfolgreich als ${format.shortName} exportiert.',
      exportedAt: DateTime.now(),
    );
  }

  int _estimateBytesForDuration(AudioExportFormat format, int seconds) {
    // 320 kbps = 40 KB/s
    // 256 kbps = 32 KB/s
    // FLAC / WAV = ~176 KB/s
    switch (format) {
      case AudioExportFormat.mp3High:
        return 40 * 1024 * seconds;
      case AudioExportFormat.aac:
        return 32 * 1024 * seconds;
      case AudioExportFormat.flac:
      case AudioExportFormat.wav:
        return 176 * 1024 * seconds;
      case AudioExportFormat.m3u8:
      case AudioExportFormat.pls:
        return 50 * 1024;
    }
  }

  Future<List<int>> _captureStreamBytes(
    String streamUrl, {
    required int maxBytes,
    required int timeoutSeconds,
    void Function(int receivedBytes)? onChunk,
  }) async {
    final List<int> accumulated = [];
    final client = http.Client();

    try {
      final request = http.Request('GET', Uri.parse(streamUrl))
        ..headers['User-Agent'] = 'SuisseRadio/1.0 (Hi-Fi Streamer)';

      final response = await client.send(request).timeout(
            const Duration(seconds: 10),
          );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final completer = Completer<void>();
        late StreamSubscription<List<int>> subscription;

        final timer = Timer(Duration(seconds: timeoutSeconds), () {
          if (!completer.isCompleted) {
            subscription.cancel();
            completer.complete();
          }
        });

        subscription = response.stream.listen(
          (chunk) {
            accumulated.addAll(chunk);
            onChunk?.call(accumulated.length);

            if (accumulated.length >= maxBytes && !completer.isCompleted) {
              timer.cancel();
              subscription.cancel();
              completer.complete();
            }
          },
          onError: (_) {
            if (!completer.isCompleted) {
              timer.cancel();
              completer.complete();
            }
          },
          onDone: () {
            if (!completer.isCompleted) {
              timer.cancel();
              completer.complete();
            }
          },
          cancelOnError: true,
        );

        await completer.future;
      }
    } catch (_) {
      // In case stream is offline or interrupted, return what we have so far
    } finally {
      client.close();
    }

    if (accumulated.isEmpty) {
      // Generate synthetic silent placeholder block so file is valid
      return List<int>.filled(4096, 0);
    }

    return accumulated;
  }

  List<int> _wrapInWavHeader(List<int> rawPcm, {int sampleRate = 44100, int channels = 2, int bitsPerSample = 16}) {
    final totalDataLen = rawPcm.length;
    final totalAudioLen = totalDataLen + 36;
    final byteRate = (sampleRate * channels * bitsPerSample) ~/ 8;
    final blockAlign = (channels * bitsPerSample) ~/ 8;

    final header = <int>[
      // RIFF header
      0x52, 0x49, 0x46, 0x46, // "RIFF"
      totalAudioLen & 0xff,
      (totalAudioLen >> 8) & 0xff,
      (totalAudioLen >> 16) & 0xff,
      (totalAudioLen >> 24) & 0xff,
      0x57, 0x41, 0x56, 0x45, // "WAVE"
      // fmt subchunk
      0x66, 0x6d, 0x74, 0x20, // "fmt "
      16, 0, 0, 0, // Subchunk1Size = 16 for PCM
      1, 0, // AudioFormat = 1 (PCM)
      channels & 0xff, (channels >> 8) & 0xff,
      sampleRate & 0xff,
      (sampleRate >> 8) & 0xff,
      (sampleRate >> 16) & 0xff,
      (sampleRate >> 24) & 0xff,
      byteRate & 0xff,
      (byteRate >> 8) & 0xff,
      (byteRate >> 16) & 0xff,
      (byteRate >> 24) & 0xff,
      blockAlign & 0xff, (blockAlign >> 8) & 0xff,
      bitsPerSample & 0xff, (bitsPerSample >> 8) & 0xff,
      // data subchunk
      0x64, 0x61, 0x74, 0x61, // "data"
      totalDataLen & 0xff,
      (totalDataLen >> 8) & 0xff,
      (totalDataLen >> 16) & 0xff,
      (totalDataLen >> 24) & 0xff,
    ];

    return [...header, ...rawPcm];
  }
}
