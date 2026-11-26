import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/playlist.dart';

class PlaylistService {
  static const String _playlistsKey = 'user_playlists_v1';
  final _uuid = const Uuid();

  Future<List<Playlist>> loadPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_playlistsKey);

    if (rawList == null || rawList.isEmpty) {
      // Default starter playlists
      final initialPlaylists = [
        Playlist(
          id: 'starter_favorites',
          name: 'Meine Favoriten-Welle',
          description: 'Die beliebtesten Sender der Schweiz',
          stationIds: ['srf3', 'radio_swiss_pop', 'vintage_radio', 'radio24'],
          colorValue: 0xFF1565C0,
          createdAt: DateTime.now(),
        ),
        Playlist(
          id: 'starter_relax',
          name: 'Entspannung & Musik',
          description: 'Ruhige Klänge und Melodien zum Abschalten',
          stationIds: ['radio_swiss_pop', 'srf_musikwelle', 'radio_melody'],
          colorValue: 0xFF00897B,
          createdAt: DateTime.now(),
        ),
      ];
      await savePlaylists(initialPlaylists);
      return initialPlaylists;
    }

    try {
      return rawList.map((str) {
        final Map<String, dynamic> map = jsonDecode(str);
        return Playlist.fromJson(map);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlaylists(List<Playlist> playlists) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = playlists.map((p) => jsonEncode(p.toJson())).toList();
    await prefs.setStringList(_playlistsKey, rawList);
  }

  Future<Playlist> createPlaylist({
    required String name,
    String description = '',
    int? colorValue,
    List<String>? initialStationIds,
  }) async {
    final playlists = await loadPlaylists();
    final newPlaylist = Playlist(
      id: _uuid.v4(),
      name: name.trim(),
      description: description.trim(),
      stationIds: initialStationIds ?? [],
      colorValue: colorValue ?? 0xFF1E88E5,
      createdAt: DateTime.now(),
    );

    playlists.add(newPlaylist);
    await savePlaylists(playlists);
    return newPlaylist;
  }

  Future<void> updatePlaylist(Playlist updated) async {
    final playlists = await loadPlaylists();
    final index = playlists.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      playlists[index] = updated;
      await savePlaylists(playlists);
    }
  }

  Future<void> deletePlaylist(String playlistId) async {
    final playlists = await loadPlaylists();
    playlists.removeWhere((p) => p.id == playlistId);
    await savePlaylists(playlists);
  }

  Future<void> addStationToPlaylist(String playlistId, String stationId) async {
    final playlists = await loadPlaylists();
    final index = playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final p = playlists[index];
      if (!p.stationIds.contains(stationId)) {
        final updatedStations = List<String>.from(p.stationIds)..add(stationId);
        playlists[index] = p.copyWith(stationIds: updatedStations);
        await savePlaylists(playlists);
      }
    }
  }

  Future<void> removeStationFromPlaylist(String playlistId, String stationId) async {
    final playlists = await loadPlaylists();
    final index = playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final p = playlists[index];
      final updatedStations = List<String>.from(p.stationIds)..remove(stationId);
      playlists[index] = p.copyWith(stationIds: updatedStations);
      await savePlaylists(playlists);
    }
  }

  Future<void> reorderStations(String playlistId, int oldIndex, int newIndex) async {
    final playlists = await loadPlaylists();
    final index = playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final p = playlists[index];
      final updatedStations = List<String>.from(p.stationIds);
      if (oldIndex < newIndex) {
        newIndex -= 1;
      }
      final station = updatedStations.removeAt(oldIndex);
      updatedStations.insert(newIndex, station);
      playlists[index] = p.copyWith(stationIds: updatedStations);
      await savePlaylists(playlists);
    }
  }
}
