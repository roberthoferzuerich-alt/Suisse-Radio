import 'package:flutter/material.dart';

enum AudioExportFormat {
  mp3High,
  flac,
  aac,
  wav,
  m3u8,
  pls,
}

extension AudioExportFormatExtension on AudioExportFormat {
  String get displayName {
    switch (this) {
      case AudioExportFormat.mp3High:
        return 'MP3 Studio HQ (320 kbps)';
      case AudioExportFormat.flac:
        return 'FLAC Lossless (Studio 24-Bit / 48 kHz)';
      case AudioExportFormat.aac:
        return 'AAC Master (256 kbps)';
      case AudioExportFormat.wav:
        return 'WAV PCM (Unkomprimiert 1411 kbps)';
      case AudioExportFormat.m3u8:
        return 'M3U8 Hi-Res Stream Playlist (.m3u8)';
      case AudioExportFormat.pls:
        return 'PLS Audio Stream Playlist (.pls)';
    }
  }

  String get shortName {
    switch (this) {
      case AudioExportFormat.mp3High:
        return 'MP3';
      case AudioExportFormat.flac:
        return 'FLAC';
      case AudioExportFormat.aac:
        return 'AAC';
      case AudioExportFormat.wav:
        return 'WAV';
      case AudioExportFormat.m3u8:
        return 'M3U8';
      case AudioExportFormat.pls:
        return 'PLS';
    }
  }

  String get fileExtension {
    switch (this) {
      case AudioExportFormat.mp3High:
        return '.mp3';
      case AudioExportFormat.flac:
        return '.flac';
      case AudioExportFormat.aac:
        return '.m4a';
      case AudioExportFormat.wav:
        return '.wav';
      case AudioExportFormat.m3u8:
        return '.m3u8';
      case AudioExportFormat.pls:
        return '.pls';
    }
  }

  String get bitrateText {
    switch (this) {
      case AudioExportFormat.mp3High:
        return '320 kbps CBR · 44.1 kHz Stereo';
      case AudioExportFormat.flac:
        return 'Verlustfrei · 24-Bit / 48 kHz';
      case AudioExportFormat.aac:
        return '256 kbps VBR · 48 kHz Stereo';
      case AudioExportFormat.wav:
        return '1411 kbps · 16-Bit / 44.1 kHz PCM';
      case AudioExportFormat.m3u8:
        return 'Extended UTF-8 Stream Tags & HQ URLs';
      case AudioExportFormat.pls:
        return 'Hi-Fi Audio Stream Index';
    }
  }

  String get description {
    switch (this) {
      case AudioExportFormat.mp3High:
        return 'Maximale MP3-Klangqualität, hervorragende Kompatibilität für alle Geräte und Autoradios.';
      case AudioExportFormat.flac:
        return '100% verlustfreie Bit-für-Bit Originaltreue für audiophile Wiedergabe und High-End Anlagen.';
      case AudioExportFormat.aac:
        return 'Moderne Hochleistungs-Kompression mit seidigen Höhen, Standard bei Apple Music und Broadcasts.';
      case AudioExportFormat.wav:
        return 'Vollständig unkomprimiertes Studio-Master-Audio ohne jeden Qualitätsverlust.';
      case AudioExportFormat.m3u8:
        return 'Universelle Streaming-Playlist mit Metadaten für VLC, Sonos, Bluesound, Kodi und Media-Server.';
      case AudioExportFormat.pls:
        return 'Klassisches Playlist-Format für Internet-Radio Player wie Winamp, Foobar2000 und Hi-Fi Streamer.';
    }
  }

  IconData get icon {
    switch (this) {
      case AudioExportFormat.mp3High:
        return Icons.music_note_rounded;
      case AudioExportFormat.flac:
        return Icons.diamond_outlined;
      case AudioExportFormat.aac:
        return Icons.graphic_eq_rounded;
      case AudioExportFormat.wav:
        return Icons.album_rounded;
      case AudioExportFormat.m3u8:
        return Icons.playlist_play_rounded;
      case AudioExportFormat.pls:
        return Icons.queue_music_rounded;
    }
  }

  bool get isPlaylistFormat =>
      this == AudioExportFormat.m3u8 || this == AudioExportFormat.pls;
}

class ExportResult {
  final bool success;
  final List<String> filePaths;
  final int totalBytes;
  final AudioExportFormat format;
  final String summary;
  final String? errorMessage;
  final DateTime exportedAt;

  const ExportResult({
    required this.success,
    required this.filePaths,
    required this.totalBytes,
    required this.format,
    required this.summary,
    this.errorMessage,
    required this.exportedAt,
  });

  String get formattedSize {
    if (totalBytes < 1024) return '$totalBytes B';
    if (totalBytes < 1024 * 1024) {
      return '${(totalBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(totalBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
