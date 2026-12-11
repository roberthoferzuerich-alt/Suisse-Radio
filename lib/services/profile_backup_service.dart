import 'dart:convert';
import 'package:flutter/material.dart';

import '../models/playlist.dart';
import 'stream_export_saver.dart';

/// Result of importing a JSON profile backup.
class ProfileImportResult {
  final bool success;
  final String message;
  final int favoritesCount;
  final int playlistsCount;

  const ProfileImportResult({
    required this.success,
    required this.message,
    this.favoritesCount = 0,
    this.playlistsCount = 0,
  });
}

/// Pure, privacy-first JSON backup & restore service for Suisse Radio profiles
/// (favorites, playlists, equalizer settings, theme mode, screen colors, URL overrides).
class ProfileBackupService {
  static const int currentSchemaVersion = 1;

  /// Encodes user profile settings into formatted JSON.
  String encodeProfile({
    required ThemeMode themeMode,
    required Set<String> favorites,
    required List<Playlist> playlists,
    required bool equalizerEnabled,
    required String equalizerPreset,
    required List<double> equalizerBands,
    required Map<String, int> screenColors,
    required Map<String, String> urlOverrides,
  }) {
    final payload = <String, dynamic>{
      'app': 'Suisse Radio',
      'schemaVersion': currentSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'themeMode': themeMode.name,
      'favorites': favorites.toList(),
      'playlists': playlists.map((p) => p.toJson()).toList(),
      'equalizer': {
        'enabled': equalizerEnabled,
        'preset': equalizerPreset,
        'bands': equalizerBands,
      },
      'screenColors': screenColors,
      'urlOverrides': urlOverrides,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Parses and validates a JSON profile backup string.
  Map<String, dynamic> decodeAndValidate(String rawJson) {
    final dynamic decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Ungültiges Backup-Format (kein JSON-Objekt).');
    }
    if (!decoded.containsKey('favorites') &&
        !decoded.containsKey('playlists') &&
        !decoded.containsKey('equalizer')) {
      throw const FormatException(
        'Die JSON-Daten enthalten keine gültigen Suisse Radio Profil-Daten.',
      );
    }
    return decoded;
  }

  /// Saves the JSON backup file (downloads directly in browser on Web,
  /// or saves to app export folder on mobile/desktop).
  Future<String> saveBackupFile(String jsonContent) async {
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final fileName = 'SuisseRadio_Profil_$stamp.json';
    final bytes = utf8.encode(jsonContent);
    return saveExportedFile(
      fileName,
      bytes,
      mimeType: 'application/json;charset=utf-8',
    );
  }
}
