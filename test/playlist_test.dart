import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suisse_radio/services/playlist_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PlaylistService Tests', () {
    test('loadPlaylists seeds default playlists when empty', () async {
      final service = PlaylistService();
      final playlists = await service.loadPlaylists();

      expect(playlists, isNotEmpty);
      expect(playlists.length, 2);
      expect(playlists.first.name, 'Meine Favoriten-Welle');
    });

    test('create, update, and delete playlist', () async {
      final service = PlaylistService();
      await service.loadPlaylists();

      final created = await service.createPlaylist(
        name: 'Rock Hits',
        description: 'Schweizer Rock',
        colorValue: 0xFFB71C1C,
        initialStationIds: ['srf3'],
      );

      expect(created.name, 'Rock Hits');
      expect(created.stationIds, ['srf3']);

      final loadedAfterCreate = await service.loadPlaylists();
      expect(loadedAfterCreate.any((p) => p.id == created.id), isTrue);

      // Add station
      await service.addStationToPlaylist(created.id, 'radio24');
      final updated = (await service.loadPlaylists()).firstWhere((p) => p.id == created.id);
      expect(updated.stationIds, ['srf3', 'radio24']);

      // Remove station
      await service.removeStationFromPlaylist(created.id, 'srf3');
      final afterRemove = (await service.loadPlaylists()).firstWhere((p) => p.id == created.id);
      expect(afterRemove.stationIds, ['radio24']);

      // Delete playlist
      await service.deletePlaylist(created.id);
      final finalPlaylists = await service.loadPlaylists();
      expect(finalPlaylists.any((p) => p.id == created.id), isFalse);
    });

    test('reorder stations in playlist', () async {
      final service = PlaylistService();
      final p = await service.createPlaylist(
        name: 'Test Reorder',
        initialStationIds: ['s1', 's2', 's3'],
      );

      await service.reorderStations(p.id, 0, 3); // move s1 to end
      final updated = (await service.loadPlaylists()).firstWhere((item) => item.id == p.id);
      expect(updated.stationIds, ['s2', 's3', 's1']);
    });
  });
}
