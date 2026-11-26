import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suisse_radio/models/radio_station.dart';
import 'package:suisse_radio/models/stream_export_format.dart';
import 'package:suisse_radio/services/stream_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const testStations = [
    RadioStation(
      id: 'srf3',
      name: 'SRF 3',
      frequency: '105.6 FM',
      city: 'Basel',
      streamUrl: 'https://stream.srg-ssr.ch/m/drs3/mp3_128',
      logoColor: Color(0xFF1A237E),
      logoText: 'SRF 3',
      listenerCount: 12000,
    ),
    RadioStation(
      id: 'swiss_pop',
      name: 'Radio Swiss Pop',
      frequency: 'Online',
      city: 'Bern',
      streamUrl: 'https://stream.srg-ssr.ch/m/rsp/mp3_128',
      logoColor: Color(0xFFAD1457),
      logoText: 'POP',
      listenerCount: 8400,
    ),
  ];

  group('AudioExportFormat properties', () {
    test('verifies all formats have valid extensions and descriptions', () {
      for (final format in AudioExportFormat.values) {
        expect(format.displayName, isNotEmpty);
        expect(format.shortName, isNotEmpty);
        expect(format.fileExtension.startsWith('.'), isTrue);
        expect(format.bitrateText, isNotEmpty);
        expect(format.description, isNotEmpty);
      }
    });

    test('checks playlist formats', () {
      expect(AudioExportFormat.m3u8.isPlaylistFormat, isTrue);
      expect(AudioExportFormat.pls.isPlaylistFormat, isTrue);
      expect(AudioExportFormat.mp3High.isPlaylistFormat, isFalse);
      expect(AudioExportFormat.flac.isPlaylistFormat, isFalse);
    });
  });

  group('StreamExportService Export Tests', () {
    test('exports m3u8 playlist with correct tags and station URLs', () async {
      final service = StreamExportService();

      final result = await service.exportStreams(
        stations: testStations,
        format: AudioExportFormat.m3u8,
        playlistTitle: 'Test Swiss Radio Playlist',
      );

      expect(result.success, isTrue);
      expect(result.filePaths, isNotEmpty);
      expect(result.format, AudioExportFormat.m3u8);

      final file = File(result.filePaths.first);
      expect(await file.exists(), isTrue);

      final content = await file.readAsString();
      expect(content.contains('#EXTM3U'), isTrue);
      expect(content.contains('#EXTINF:-1'), isTrue);
      expect(content.contains('SRF 3'), isTrue);
      expect(content.contains('Radio Swiss Pop'), isTrue);
      expect(content.contains('https://stream.srg-ssr.ch/m/drs3/mp3_128'), isTrue);
    });

    test('exports pls playlist format', () async {
      final service = StreamExportService();

      final result = await service.exportStreams(
        stations: testStations,
        format: AudioExportFormat.pls,
        playlistTitle: 'Test PLS Export',
      );

      expect(result.success, isTrue);
      final file = File(result.filePaths.first);
      final content = await file.readAsString();

      expect(content.contains('[playlist]'), isTrue);
      expect(content.contains('NumberOfEntries=2'), isTrue);
      expect(content.contains('File1=https://stream.srg-ssr.ch/m/drs3/mp3_128'), isTrue);
      expect(content.contains('Title1='), isTrue);
      expect(content.contains('Version=2'), isTrue);
    });

    test('returns failure when station list is empty', () async {
      final service = StreamExportService();

      final result = await service.exportStreams(
        stations: [],
        format: AudioExportFormat.mp3High,
      );

      expect(result.success, isFalse);
      expect(result.filePaths, isEmpty);
      expect(result.errorMessage, isNotNull);
    });
  });
}
