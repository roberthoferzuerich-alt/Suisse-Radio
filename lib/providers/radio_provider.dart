import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../models/radio_station.dart';
import '../models/playlist.dart';
import '../data/swiss_stations.dart';
import '../services/audio_player_service.dart';
import '../services/favorites_service.dart';
import '../services/radio_browser_service.dart';
import '../services/database_service.dart';
import '../services/playlist_service.dart';
import '../services/profile_backup_service.dart';
import '../services/stream_resolver_service.dart';

enum AppScreen { all, top20, favorites, playlists }

enum SwissRegion { all, deutschschweiz, romandie, tessin }

extension SwissRegionExtension on SwissRegion {
  String get displayName {
    switch (this) {
      case SwissRegion.all:
        return 'Alle Regionen';
      case SwissRegion.deutschschweiz:
        return 'Deutschschweiz';
      case SwissRegion.romandie:
        return 'Romandie';
      case SwissRegion.tessin:
        return 'Tessin';
    }
  }

  String get shortLabel {
    switch (this) {
      case SwissRegion.all:
        return '🇨🇭 Alle';
      case SwissRegion.deutschschweiz:
        return '🏔️ Deutschschweiz';
      case SwissRegion.romandie:
        return '🥐 Romandie';
      case SwissRegion.tessin:
        return '☀️ Tessin';
    }
  }
}

enum LoadingState { idle, loading, loaded, error }

enum EqualizerPreset {
  flat,
  speech,
  bassBoost,
  trebleBoost,
  popRock,
  custom,
}

extension EqualizerPresetExtension on EqualizerPreset {
  String get displayName {
    switch (this) {
      case EqualizerPreset.flat:
        return 'Normal';
      case EqualizerPreset.speech:
        return 'Sprache (News)';
      case EqualizerPreset.bassBoost:
        return 'Bass Boost';
      case EqualizerPreset.trebleBoost:
        return 'Höhen Boost';
      case EqualizerPreset.popRock:
        return 'Pop / Rock';
      case EqualizerPreset.custom:
        return 'Benutzerdefiniert';
    }
  }

  List<double> get bandValues {
    switch (this) {
      case EqualizerPreset.flat:
        return [0.0, 0.0, 0.0, 0.0, 0.0];
      case EqualizerPreset.speech:
        return [-4.0, -2.0, 5.0, 4.0, 1.0];
      case EqualizerPreset.bassBoost:
        return [6.0, 4.0, 0.0, -1.0, -2.0];
      case EqualizerPreset.trebleBoost:
        return [-2.0, -1.0, 1.0, 5.0, 6.0];
      case EqualizerPreset.popRock:
        return [4.0, 2.0, -2.0, 3.0, 4.0];
      case EqualizerPreset.custom:
        return [0.0, 0.0, 0.0, 0.0, 0.0];
    }
  }
}

class RadioProvider extends ChangeNotifier {
  final AudioPlayerService _audioService = AudioPlayerService();
  final FavoritesService _favoritesService = FavoritesService();
  final RadioBrowserService _browserService = RadioBrowserService();
  final DatabaseService _dbService = DatabaseService.instance;
  final PlaylistService _playlistService = PlaylistService();
  final StreamResolverService _streamResolverService = StreamResolverService();

  List<RadioStation> _stations = List<RadioStation>.from(swissStations);
  List<RadioStation> get allStations => _stations;

  LoadingState _loadingState = LoadingState.idle;
  LoadingState get loadingState => _loadingState;

  RadioStation? _currentStation;
  RadioStation? get currentStation => _currentStation;

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  bool _isBuffering = false;
  bool get isLoading => _isBuffering;

  double _volume = 1.0;
  double _previousVolume = 1.0;
  double get volume => _volume;
  bool get isMuted => _volume == 0.0;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Set<String> _favorites = {};
  Set<String> get favorites => _favorites;

  // ── Live ICY Track Metadata ───────────────────────────────────────────────
  String? _currentTrackTitle;
  String? get currentTrackTitle => _currentTrackTitle;

  // ── Recently Played Stations ──────────────────────────────────────────────
  static const int _maxRecentStations = 8;
  List<String> _recentStationIds = [];
  List<RadioStation> get recentStations {
    final result = <RadioStation>[];
    for (final id in _recentStationIds) {
      final station = _stations.where((s) => s.id == id).firstOrNull;
      if (station != null) {
        result.add(station);
      }
    }
    return result;
  }

  AppScreen _currentScreen = AppScreen.top20;
  AppScreen get currentScreen => _currentScreen;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _showSearch = false;
  bool get showSearch => _showSearch;

  // ── Playlist & Queue State ────────────────────────────────────────────────
  List<Playlist> _playlists = [];
  List<Playlist> get playlists => _playlists;

  Playlist? _activePlaylist;
  Playlist? get activePlaylist => _activePlaylist;

  List<RadioStation> _currentQueue = [];
  List<RadioStation> get currentQueue => _currentQueue;

  // ── Theme Mode & Region Filter ────────────────────────────────────────────
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  SwissRegion _selectedRegion = SwissRegion.all;
  SwissRegion get selectedRegion => _selectedRegion;

  static SwissRegion classifyRegion(RadioStation station) {
    final haystack = '${station.name} ${station.city}'.toLowerCase();
    const tessinKeywords = [
      'rsi',
      'rete uno',
      'rete due',
      'rete tre',
      'radio 3i',
      'fiume ticino',
      'ticino',
      'tessin',
      'lugano',
      'bellinzona',
      'locarno',
      'mendrisio',
      'chiasso',
      'svizzera italiana',
    ];
    for (final k in tessinKeywords) {
      if (haystack.contains(k)) return SwissRegion.tessin;
    }

    const romandieKeywords = [
      'rts',
      'couleur 3',
      'couleur3',
      'espace 2',
      'option musique',
      'la 1ère',
      'la 1ere',
      'rhône',
      'rhone fm',
      'lfm',
      'one fm',
      'rouge',
      'radio lac',
      'rfj',
      'rjb',
      'rtn',
      'radio fr',
      'radio chablais',
      'genève',
      'geneve',
      'genf',
      'lausanne',
      'fribourg',
      'neuchâtel',
      'neuchatel',
      'valais',
      'vaud',
      'jura',
      'romand',
      'suisse romande',
    ];
    for (final k in romandieKeywords) {
      if (haystack.contains(k)) return SwissRegion.romandie;
    }

    return SwissRegion.deutschschweiz;
  }

  void setRegionFilter(SwissRegion region) {
    if (_selectedRegion == region) return;
    _selectedRegion = region;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _favoritesService.saveThemeMode(mode.name);
  }

  // ── Screen Colors ──────────────────────────────────────────────────────────
  final Map<AppScreen, Color> _screenColors = {
    AppScreen.all: const Color(0xFF1565C0),
    AppScreen.top20: const Color(0xFF6A1B9A),
    AppScreen.favorites: const Color(0xFFD81B60),
    AppScreen.playlists: const Color(0xFF00897B),
  };

  Color getScreenColor(AppScreen screen) {
    return _screenColors[screen] ?? const Color(0xFF1565C0);
  }

  Color get currentScreenColor => getScreenColor(_currentScreen);

  Color get currentScreenColorDark {
    final color = currentScreenColor;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness - 0.12).clamp(0.0, 1.0)).toColor();
  }

  RadioProvider() {
    _init();
  }

  Future<void> _init() async {
    await _loadThemeMode();
    await _loadScreenColors();
    await _loadEqualizerSettings();
    await _loadPlaylists();

    // Seed database on first launch if needed
    if (!await _dbService.hasStations()) {
      await _dbService.seedDatabase(swissStations);
    }
    _stations = await _dbService.getStations();

    _favorites = await _favoritesService.loadFavorites();
    _recentStationIds = await _favoritesService.loadRecentStationIds();
    notifyListeners();

    final urlOverrides = await _favoritesService.loadUrlOverrides();

    _audioService.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isBuffering =
          state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      notifyListeners();
    });

    _audioService.icyMetadataStream.listen((metadata) {
      final rawTitle = metadata?.info?.title?.trim();
      final stationName = _currentStation?.name.trim().toLowerCase();
      final cleaned = (rawTitle != null &&
              rawTitle.isNotEmpty &&
              rawTitle.toLowerCase() != stationName)
          ? rawTitle
          : null;
      if (cleaned != _currentTrackTitle) {
        _currentTrackTitle = cleaned;
        notifyListeners();
      }
    });

    await fetchStations(urlOverrides);
    // Background health check on top favorites without blocking startup
    unawaited(_runBackgroundStreamHealthCheck());
  }

  /// Proactively verifies favorite and top stations in background on app start.
  Future<void> _runBackgroundStreamHealthCheck() async {
    try {
      // Pick top 5 stations (favorited first, then top 20)
      final candidateStations = <RadioStation>[];
      for (final favId in _favorites.take(3)) {
        final s = _stations.where((st) => st.id == favId).firstOrNull;
        if (s != null) candidateStations.add(s);
      }
      for (final s in _stations.where((st) => st.isTop20).take(5)) {
        if (!candidateStations.any((c) => c.id == s.id)) {
          candidateStations.add(s);
        }
      }

      for (final station in candidateStations) {
        final result = await _streamResolverService.verifyOrResolveStation(
          station,
          timeout: const Duration(seconds: 3),
        );
        if (result.wasUpdated && result.resolvedUrl != null) {
          await saveAndApplyUrlOverride(station.id, result.resolvedUrl!);
        }
      }
    } catch (_) {
      // Health check is best-effort and silent
    }
  }

  Future<void> _loadThemeMode() async {
    final saved = await _favoritesService.loadThemeMode();
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
    notifyListeners();
  }

  Future<void> _loadPlaylists() async {
    _playlists = await _playlistService.loadPlaylists();
    notifyListeners();
  }

  Future<void> _loadScreenColors() async {
    final saved = await _favoritesService.loadScreenColors();
    for (final screen in AppScreen.values) {
      if (saved.containsKey(screen.name)) {
        _screenColors[screen] = Color(saved[screen.name]!);
      }
    }
    notifyListeners();
  }

  Future<void> setScreenColor(AppScreen screen, Color color) async {
    _screenColors[screen] = color;
    notifyListeners();
    final colorInt = (color.a * 255).round() << 24 |
                     (color.r * 255).round() << 16 |
                     (color.g * 255).round() << 8  |
                     (color.b * 255).round();
    await _favoritesService.saveScreenColor(screen.name, colorInt);
  }

  Future<void> resetScreenColors() async {
    _screenColors[AppScreen.all] = const Color(0xFF1565C0);
    _screenColors[AppScreen.top20] = const Color(0xFF6A1B9A);
    _screenColors[AppScreen.favorites] = const Color(0xFFD81B60);
    _screenColors[AppScreen.playlists] = const Color(0xFF00897B);
    notifyListeners();
    await _favoritesService.clearScreenColors();
  }

  Future<void> saveAndApplyUrlOverride(String stationId, String newUrl) async {
    await _favoritesService.saveUrlOverride(stationId, newUrl);
    await _dbService.updateStationUrl(stationId, newUrl);
    updateStationUrl(stationId, newUrl);
  }

  Future<void> fetchStations([Map<String, String>? urlOverrides]) async {
    _loadingState = LoadingState.loading;
    notifyListeners();

    try {
      final apiStations = await _browserService.fetchSwissStations();

      if (apiStations.isNotEmpty) {
        apiStations.sort((a, b) => b.listenerCount.compareTo(a.listenerCount));

        final mappedStations = apiStations
            .asMap()
            .entries
            .map((entry) {
              final idx = entry.key;
              final station = entry.value;
              return (idx < 20 && station.listenerCount > 0)
                  ? station.copyWith(isTop20: true)
                  : station;
            })
            .toList(growable: true);

        await _dbService.updateStations(mappedStations);
        _loadingState = LoadingState.loaded;
      } else {
        _loadingState = LoadingState.error;
      }
    } catch (e) {
      _loadingState = LoadingState.error;
    } finally {
      // Always load from DB after fetch attempt
      _stations = await _dbService.getStations();
      _applyUrlOverrides(urlOverrides);
      notifyListeners();
    }

    notifyListeners();
  }

  List<RadioStation> get displayedStations {
    List<RadioStation> filteredStations;

    switch (_currentScreen) {
      case AppScreen.top20:
        filteredStations = _stations
            .where((s) => s.isTop20)
            .toList(growable: true);
        break;
      case AppScreen.favorites:
        filteredStations =
            _stations
                .where((s) => _favorites.contains(s.id))
                .toList(growable: true)
              ..sort((a, b) => b.listenerCount.compareTo(a.listenerCount));
        break;
      case AppScreen.all:
        filteredStations = _stations
            .where(
              (s) =>
                  _selectedRegion == SwissRegion.all ||
                  classifyRegion(s) == _selectedRegion,
            )
            .toList(growable: true)
          ..sort((a, b) => a.name.compareTo(b.name));
        break;
      case AppScreen.playlists:
        filteredStations = List<RadioStation>.from(_stations)
          ..sort((a, b) => a.name.compareTo(b.name));
        break;
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filteredStations = filteredStations
          .where(
            (s) =>
                s.name.toLowerCase().contains(query) ||
                s.city.toLowerCase().contains(query) ||
                s.frequency.toLowerCase().contains(query) ||
                s.streamUrl.toLowerCase().contains(query),
          )
          .toList(growable: true);
    }

    return filteredStations;
  }

  // ── Playlist Operations ───────────────────────────────────────────────────
  Future<Playlist> createPlaylist({
    required String name,
    String description = '',
    int? colorValue,
    List<String>? initialStationIds,
  }) async {
    final p = await _playlistService.createPlaylist(
      name: name,
      description: description,
      colorValue: colorValue,
      initialStationIds: initialStationIds,
    );
    await _loadPlaylists();
    return p;
  }

  Future<void> updatePlaylist(Playlist playlist) async {
    await _playlistService.updatePlaylist(playlist);
    await _loadPlaylists();
    if (_activePlaylist?.id == playlist.id) {
      _activePlaylist = playlist;
      _currentQueue = getStationsForPlaylist(playlist);
    }
  }

  Future<void> deletePlaylist(String playlistId) async {
    await _playlistService.deletePlaylist(playlistId);
    if (_activePlaylist?.id == playlistId) {
      _activePlaylist = null;
    }
    await _loadPlaylists();
  }

  Future<void> addStationToPlaylist(String playlistId, String stationId) async {
    await _playlistService.addStationToPlaylist(playlistId, stationId);
    await _loadPlaylists();
    if (_activePlaylist?.id == playlistId) {
      _currentQueue = getStationsForPlaylist(_activePlaylist!);
    }
  }

  Future<void> removeStationFromPlaylist(String playlistId, String stationId) async {
    await _playlistService.removeStationFromPlaylist(playlistId, stationId);
    await _loadPlaylists();
    if (_activePlaylist?.id == playlistId) {
      _currentQueue = getStationsForPlaylist(_activePlaylist!);
    }
  }

  Future<void> reorderPlaylistStations(String playlistId, int oldIndex, int newIndex) async {
    await _playlistService.reorderStations(playlistId, oldIndex, newIndex);
    await _loadPlaylists();
    if (_activePlaylist?.id == playlistId) {
      _currentQueue = getStationsForPlaylist(_activePlaylist!);
    }
  }

  List<RadioStation> getStationsForPlaylist(Playlist playlist) {
    final stationMap = {for (final s in _stations) s.id: s};
    final List<RadioStation> list = [];
    for (final id in playlist.stationIds) {
      if (stationMap.containsKey(id)) {
        list.add(stationMap[id]!);
      }
    }
    return list;
  }

  bool isStationInPlaylist(String playlistId, String stationId) {
    final p = _playlists.firstWhere(
      (element) => element.id == playlistId,
      orElse: () => Playlist(
        id: '',
        name: '',
        stationIds: [],
        colorValue: 0,
        createdAt: DateTime.now(),
      ),
    );
    return p.stationIds.contains(stationId);
  }

  // ── Playback Controls ─────────────────────────────────────────────────────
  Future<void> playStation(
    RadioStation station, {
    List<RadioStation>? queue,
    Playlist? fromPlaylist,
  }) async {
    _errorMessage = null;

    if (queue != null) {
      _currentQueue = List<RadioStation>.from(queue);
    } else if (_currentQueue.isEmpty || !_currentQueue.any((s) => s.id == station.id)) {
      _currentQueue = displayedStations;
    }

    if (fromPlaylist != null) {
      _activePlaylist = fromPlaylist;
    }

    if (_currentStation?.id == station.id) {
      if (_isPlaying) {
        await _audioService.pause();
      } else {
        _isBuffering = true;
        notifyListeners();
        try {
          await _audioService.resume();
        } catch (e) {
          _errorMessage = '⚠️ Stream nicht verfügbar: ${station.name}';
          _isBuffering = false;
          notifyListeners();
        }
      }
      return;
    }

    _currentStation = station;
    _currentTrackTitle = null;
    _isBuffering = true;
    _isPlaying = false;
    notifyListeners();
    unawaited(_recordRecentStation(station.id));

    try {
      await _audioService.play(
        station.streamUrl,
        id: station.id,
        title: station.name,
        logoUrl: station.logoUrl,
      );
    } catch (e) {
      // ── Auto-Recovery: Try to resolve an alternative/updated stream URL ──
      final recoverySuccess = await _attemptStreamAutoRecovery(station);
      if (!recoverySuccess) {
        _errorMessage = '⚠️ Stream nicht verfügbar: ${station.name}';
        _isBuffering = false;
        notifyListeners();
        return;
      }
    }

    _isBuffering = false;
    notifyListeners();
  }

  /// Attempts to automatically resolve and play a fresh stream URL for [station].
  Future<bool> _attemptStreamAutoRecovery(RadioStation station) async {
    try {
      _errorMessage = '🔄 Aktualisiere Stream für ${station.name}...';
      notifyListeners();

      final result = await _streamResolverService.verifyOrResolveStation(station);
      if (result.isWorking && result.resolvedUrl != null && result.resolvedUrl != station.streamUrl) {
        final newUrl = result.resolvedUrl!;
        // Save override and update DB
        await saveAndApplyUrlOverride(station.id, newUrl);
        
        final updatedStation = _stations.firstWhere(
          (s) => s.id == station.id,
          orElse: () => station.copyWith(streamUrl: newUrl),
        );
        _currentStation = updatedStation;

        // Try playing with the updated URL
        await _audioService.play(
          newUrl,
          id: updatedStation.id,
          title: updatedStation.name,
          logoUrl: updatedStation.logoUrl,
        );

        _errorMessage = '✅ Stream für ${station.name} erfolgreich aktualisiert!';
        notifyListeners();
        return true;
      }
    } catch (_) {
      // Recovery failed
    }
    return false;
  }

  /// Manually checks and repairs a station's stream URL on request.
  Future<StreamCheckResult> checkAndRepairStation(RadioStation station) async {
    final result = await _streamResolverService.verifyOrResolveStation(station);
    if (result.wasUpdated && result.resolvedUrl != null) {
      await saveAndApplyUrlOverride(station.id, result.resolvedUrl!);
    }
    return result;
  }

  Future<void> playPlaylist(Playlist playlist) async {
    final stations = getStationsForPlaylist(playlist);
    if (stations.isEmpty) return;
    _activePlaylist = playlist;
    _currentQueue = stations;
    await playStation(stations.first, queue: stations, fromPlaylist: playlist);
  }

  bool get hasNext => _currentQueue.length > 1 && _currentStation != null;
  bool get hasPrevious => _currentQueue.length > 1 && _currentStation != null;

  Future<void> playNext() async {
    if (_currentQueue.isEmpty || _currentStation == null) return;
    final currentIndex = _currentQueue.indexWhere((s) => s.id == _currentStation!.id);
    final nextIndex = currentIndex == -1 ? 0 : (currentIndex + 1) % _currentQueue.length;
    await playStation(_currentQueue[nextIndex], queue: _currentQueue, fromPlaylist: _activePlaylist);
  }

  Future<void> playPrevious() async {
    if (_currentQueue.isEmpty || _currentStation == null) return;
    final currentIndex = _currentQueue.indexWhere((s) => s.id == _currentStation!.id);
    final prevIndex = currentIndex == -1
        ? 0
        : (currentIndex - 1 + _currentQueue.length) % _currentQueue.length;
    await playStation(_currentQueue[prevIndex], queue: _currentQueue, fromPlaylist: _activePlaylist);
  }

  Future<void> togglePlayPause() async {
    if (_currentStation == null) return;

    if (_isPlaying) {
      await _audioService.pause();
    } else {
      _isBuffering = true;
      notifyListeners();
      try {
        await _audioService.resume();
      } catch (e) {
        _errorMessage = '⚠️ Wiedergabe fehlgeschlagen.';
        _isBuffering = false;
        notifyListeners();
      }
    }
  }

  Future<void> stopRadio() async {
    await _audioService.stop();
    _currentStation = null;
    _isPlaying = false;
    _isBuffering = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    _volume = clamped;
    if (clamped > 0.0) {
      _previousVolume = clamped;
    }
    await _audioService.setVolume(clamped);
    notifyListeners();
  }

  Future<void> toggleMute() async {
    if (_volume > 0.0) {
      _previousVolume = _volume;
      await setVolume(0.0);
    } else {
      await setVolume(_previousVolume > 0.0 ? _previousVolume : 0.8);
    }
  }

  Future<void> adjustVolume(double delta) async {
    await setVolume((_volume + delta).clamp(0.0, 1.0));
  }

  Future<void> _recordRecentStation(String stationId) async {
    _recentStationIds = [
      stationId,
      ..._recentStationIds.where((id) => id != stationId),
    ].take(_maxRecentStations).toList();
    notifyListeners();
    await _favoritesService.saveRecentStationIds(_recentStationIds);
  }

  bool isFavorite(String id) => _favorites.contains(id);

  Future<void> toggleFavorite(String id) async {
    final updatedFavorites = Set<String>.from(_favorites);

    if (updatedFavorites.contains(id)) {
      updatedFavorites.remove(id);
    } else {
      updatedFavorites.add(id);
    }

    _favorites = updatedFavorites;
    await _favoritesService.saveFavorites(_favorites);
    notifyListeners();
  }

  void updateStationUrl(String stationId, String newUrl) {
    final stationIndex = _stations.indexWhere((s) => s.id == stationId);
    if (stationIndex == -1) return;

    final updatedStations = List<RadioStation>.from(_stations);
    updatedStations[stationIndex] = updatedStations[stationIndex].copyWith(
      streamUrl: newUrl,
    );
    _stations = updatedStations;

    if (_currentStation?.id == stationId) {
      _currentStation = _stations[stationIndex];
      if (_isPlaying || _isBuffering) {
        playStation(_currentStation!);
      }
    }

    notifyListeners();
  }

  void _applyUrlOverrides(Map<String, String>? urlOverrides) {
    if (urlOverrides == null || urlOverrides.isEmpty) return;

    _stations = _stations
        .map((station) {
          final override = urlOverrides[station.id];
          return override != null
              ? station.copyWith(streamUrl: override)
              : station;
        })
        .toList(growable: true);

    notifyListeners();
  }

  Future<void> saveUrlOverride(String stationId, String newUrl) async {
    await _favoritesService.saveUrlOverride(stationId, newUrl);
  }

  void setScreen(AppScreen screen) {
    _currentScreen = screen;
    _searchQuery = '';
    _showSearch = false;
    notifyListeners();
  }

  void toggleSearch() {
    _showSearch = !_showSearch;
    if (!_showSearch) _searchQuery = '';
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> addStation(RadioStation station) async {
    await _dbService.insertStation(station);
    _stations.add(station);
    notifyListeners();
  }

  Future<void> updateStation(RadioStation station) async {
    await _dbService.updateStation(station);
    final index = _stations.indexWhere((s) => s.id == station.id);
    if (index != -1) {
      _stations[index] = station;
    }
    if (currentStation?.id == station.id) {
      _currentStation = station;
    }
    notifyListeners();
  }

  // ── Sleep Timer State ──────────────────────────────────────────────────────
  Timer? _sleepTimer;
  Duration _sleepTimerRemaining = Duration.zero;
  Duration _sleepTimerTotal = Duration.zero;
  bool _shouldExitAppOnTimer = true;

  bool get isSleepTimerActive => _sleepTimer != null && _sleepTimer!.isActive;
  Duration get sleepTimerRemaining => _sleepTimerRemaining;
  Duration get sleepTimerTotal => _sleepTimerTotal;
  bool get shouldExitAppOnTimer => _shouldExitAppOnTimer;

  void setShouldExitAppOnTimer(bool value) {
    _shouldExitAppOnTimer = value;
    notifyListeners();
  }

  void startSleepTimer(Duration duration, {bool? exitApp}) {
    cancelSleepTimer();
    if (exitApp != null) {
      _shouldExitAppOnTimer = exitApp;
    }
    _sleepTimerTotal = duration;
    _sleepTimerRemaining = duration;
    notifyListeners();

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sleepTimerRemaining.inSeconds > 1) {
        _sleepTimerRemaining -= const Duration(seconds: 1);
        notifyListeners();
      } else {
        _onSleepTimerFired();
      }
    });
  }

  void addMinutesToSleepTimer(int minutes) {
    if (isSleepTimerActive) {
      _sleepTimerRemaining += Duration(minutes: minutes);
      _sleepTimerTotal += Duration(minutes: minutes);
      notifyListeners();
    } else {
      startSleepTimer(Duration(minutes: minutes));
    }
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerRemaining = Duration.zero;
    _sleepTimerTotal = Duration.zero;
    notifyListeners();
  }

  Future<void> _onSleepTimerFired() async {
    cancelSleepTimer();
    await stopRadio();
    if (_shouldExitAppOnTimer && !kIsWeb) {
      await SystemNavigator.pop();
    }
  }

  // ── Equalizer State ────────────────────────────────────────────────────────
  static const List<String> equalizerFrequencies = [
    '60 Hz',
    '230 Hz',
    '910 Hz',
    '3.6 kHz',
    '14 kHz',
  ];

  static const List<String> equalizerBandLabels = [
    'Bass',
    'Tiefmitten',
    'Mitten',
    'Höhen',
    'Superhöhen',
  ];

  bool _equalizerEnabled = false;
  bool get isEqualizerEnabled => _equalizerEnabled;

  EqualizerPreset _activeEqualizerPreset = EqualizerPreset.flat;
  EqualizerPreset get activeEqualizerPreset => _activeEqualizerPreset;

  List<double> _equalizerBands = [0.0, 0.0, 0.0, 0.0, 0.0];
  List<double> get equalizerBands => List.unmodifiable(_equalizerBands);

  Future<void> setEqualizerEnabled(bool enabled) async {
    _equalizerEnabled = enabled;
    notifyListeners();
    await _applyHardwareEqualizer();
    await _saveEqualizer();
  }

  Future<void> setEqualizerPreset(EqualizerPreset preset) async {
    _activeEqualizerPreset = preset;
    if (preset != EqualizerPreset.custom) {
      _equalizerBands = List<double>.from(preset.bandValues);
    }
    notifyListeners();
    await _applyHardwareEqualizer();
    await _saveEqualizer();
  }

  Future<void> setEqualizerBandGain(int bandIndex, double gainDb) async {
    if (bandIndex < 0 || bandIndex >= _equalizerBands.length) return;
    _equalizerBands[bandIndex] = gainDb.clamp(-12.0, 12.0);
    _activeEqualizerPreset = EqualizerPreset.custom;
    notifyListeners();
    await _applyHardwareEqualizer();
    await _saveEqualizer();
  }

  Future<void> resetEqualizer() async {
    _equalizerEnabled = false;
    _activeEqualizerPreset = EqualizerPreset.flat;
    _equalizerBands = [0.0, 0.0, 0.0, 0.0, 0.0];
    notifyListeners();
    await _applyHardwareEqualizer();
    await _saveEqualizer();
  }

  Future<void> _applyHardwareEqualizer() async {
    await _audioService.setEqualizerEnabled(_equalizerEnabled);
    if (_equalizerEnabled) {
      await _audioService.setEqualizerBandGains(_equalizerBands);
    }
  }

  Future<void> _saveEqualizer() async {
    await _favoritesService.saveEqualizerSettings(
      enabled: _equalizerEnabled,
      presetName: _activeEqualizerPreset.name,
      bands: _equalizerBands,
    );
  }

  final ProfileBackupService _backupService = ProfileBackupService();

  /// Exports all user settings, favorites, playlists, equalizer & colors as JSON.
  Future<String> exportProfileJson() async {
    final urlOverrides = await _favoritesService.loadUrlOverrides();
    final colorMap = <String, int>{};
    for (final entry in _screenColors.entries) {
      final c = entry.value;
      colorMap[entry.key.name] = (c.a * 255).round() << 24 |
          (c.r * 255).round() << 16 |
          (c.g * 255).round() << 8 |
          (c.b * 255).round();
    }
    return _backupService.encodeProfile(
      themeMode: _themeMode,
      favorites: _favorites,
      playlists: _playlists,
      equalizerEnabled: _equalizerEnabled,
      equalizerPreset: _activeEqualizerPreset.name,
      equalizerBands: _equalizerBands,
      screenColors: colorMap,
      urlOverrides: urlOverrides,
    );
  }

  /// Saves the exported JSON profile backup to a file / browser download.
  Future<String> exportProfileToFile() async {
    final jsonStr = await exportProfileJson();
    return _backupService.saveBackupFile(jsonStr);
  }

  /// Imports a previously exported JSON profile backup.
  Future<ProfileImportResult> importProfileJson(String rawJson) async {
    try {
      final data = _backupService.decodeAndValidate(rawJson);

      // Theme mode
      final themeStr = data['themeMode'] as String?;
      if (themeStr != null) {
        final mode = ThemeMode.values.firstWhere(
          (m) => m.name == themeStr,
          orElse: () => ThemeMode.system,
        );
        await setThemeMode(mode);
      }

      // Favorites
      int favCount = _favorites.length;
      if (data['favorites'] is List) {
        final importedFavs = (data['favorites'] as List)
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toSet();
        _favorites = importedFavs;
        favCount = importedFavs.length;
        await _favoritesService.saveFavorites(_favorites);
      }

      // Playlists
      int plCount = _playlists.length;
      if (data['playlists'] is List) {
        final importedPlaylists = (data['playlists'] as List)
            .whereType<Map>()
            .map((m) => Playlist.fromJson(Map<String, dynamic>.from(m)))
            .toList();
        if (importedPlaylists.isNotEmpty) {
          _playlists = importedPlaylists;
          plCount = importedPlaylists.length;
          await _playlistService.savePlaylists(_playlists);
        }
      }

      // Equalizer
      if (data['equalizer'] is Map) {
        final eq = Map<String, dynamic>.from(data['equalizer'] as Map);
        _equalizerEnabled = eq['enabled'] as bool? ?? _equalizerEnabled;
        final presetName = eq['preset'] as String?;
        if (presetName != null) {
          _activeEqualizerPreset = EqualizerPreset.values.firstWhere(
            (p) => p.name == presetName,
            orElse: () => EqualizerPreset.flat,
          );
        }
        if (eq['bands'] is List && (eq['bands'] as List).length == 5) {
          _equalizerBands = (eq['bands'] as List)
              .map((v) => (v as num).toDouble().clamp(-12.0, 12.0))
              .toList();
        }
        await _applyHardwareEqualizer();
        await _saveEqualizer();
      }

      // Screen colors
      if (data['screenColors'] is Map) {
        final colors = Map<String, dynamic>.from(data['screenColors'] as Map);
        for (final screen in AppScreen.values) {
          final val = colors[screen.name];
          if (val is int) {
            _screenColors[screen] = Color(val);
            await _favoritesService.saveScreenColor(screen.name, val);
          }
        }
      }

      // URL overrides
      if (data['urlOverrides'] is Map) {
        final overrides = Map<String, dynamic>.from(data['urlOverrides'] as Map);
        for (final entry in overrides.entries) {
          final url = entry.value?.toString().trim() ?? '';
          if (url.isNotEmpty) {
            await saveAndApplyUrlOverride(entry.key, url);
          }
        }
      }

      notifyListeners();
      return ProfileImportResult(
        success: true,
        message: 'Profil erfolgreich wiederhergestellt ($favCount Favoriten, $plCount Playlists).',
        favoritesCount: favCount,
        playlistsCount: plCount,
      );
    } catch (e) {
      return ProfileImportResult(
        success: false,
        message: 'Import fehlgeschlagen: $e',
      );
    }
  }

  Future<void> _loadEqualizerSettings() async {
    final settings = await _favoritesService.loadEqualizerSettings();
    if (settings != null) {
      _equalizerEnabled = settings['enabled'] as bool? ?? false;
      final presetStr = settings['preset'] as String? ?? 'flat';
      _activeEqualizerPreset = EqualizerPreset.values.firstWhere(
        (p) => p.name == presetStr,
        orElse: () => EqualizerPreset.flat,
      );
      final loadedBands = settings['bands'] as List<double>?;
      if (loadedBands != null && loadedBands.length == 5) {
        _equalizerBands = List<double>.from(loadedBands);
      } else {
        _equalizerBands = List<double>.from(_activeEqualizerPreset.bandValues);
      }
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    super.dispose();
  }
}
