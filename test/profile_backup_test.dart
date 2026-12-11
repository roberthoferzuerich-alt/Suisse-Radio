import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:suisse_radio/models/playlist.dart';
import 'package:suisse_radio/models/radio_station.dart';
import 'package:suisse_radio/providers/radio_provider.dart';
import 'package:suisse_radio/services/profile_backup_service.dart';

void main() {
  group('ProfileBackupService Tests', () {
    test('encodes and validates profile JSON round-trip', () {
      final service = ProfileBackupService();
      final playlist = Playlist(
        id: 'pl_1',
        name: 'Schweizer Mix',
        description: 'Lieblingssender',
        stationIds: const ['srf3', 'rts_couleur3'],
        colorValue: 0xFF1565C0,
        createdAt: DateTime(2026, 12, 11),
      );

      final encoded = service.encodeProfile(
        themeMode: ThemeMode.dark,
        favorites: {'srf3', 'radio_swiss_pop'},
        playlists: [playlist],
        equalizerEnabled: true,
        equalizerPreset: 'popRock',
        equalizerBands: const [4.0, 2.0, -2.0, 3.0, 4.0],
        screenColors: const {'all': 0xFF1565C0},
        urlOverrides: const {'srf3': 'https://stream.srg-ssr.ch/m/drs3/mp3_128'},
      );

      final decoded = service.decodeAndValidate(encoded);
      expect(decoded['app'], 'Suisse Radio');
      expect(decoded['themeMode'], 'dark');
      expect((decoded['favorites'] as List).length, 2);
      expect((decoded['playlists'] as List).length, 1);
      expect((decoded['equalizer'] as Map)['enabled'], isTrue);
    });

    test('decodeAndValidate throws on invalid JSON structure', () {
      final service = ProfileBackupService();
      expect(
        () => service.decodeAndValidate('{"hello": "world"}'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('SwissRegion Classification Tests', () {
    RadioStation makeStation(String name, String city) => RadioStation(
          id: name.toLowerCase(),
          name: name,
          frequency: 'Online',
          city: city,
          streamUrl: 'https://example.com/stream',
          logoColor: Colors.blue,
          logoText: 'CH',
        );

    test('classifies Deutschschweiz, Romandie, and Tessin correctly', () {
      expect(
        RadioProvider.classifyRegion(makeStation('SRF 3', 'Basel')),
        SwissRegion.deutschschweiz,
      );
      expect(
        RadioProvider.classifyRegion(makeStation('RTS Couleur 3', 'Lausanne')),
        SwissRegion.romandie,
      );
      expect(
        RadioProvider.classifyRegion(makeStation('RSI Rete Uno', 'Lugano')),
        SwissRegion.tessin,
      );
    });
  });
}
