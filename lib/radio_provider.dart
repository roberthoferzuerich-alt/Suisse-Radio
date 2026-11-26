import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/radio_station.dart';
import '../data/swiss_stations.dart';
import '../services/audio_player_service.dart';
import '../services/favorites_service.dart';
import '../services/radio_browser_service.dart';

enum AppScreen { all, top20, favorites }

/// Possible states when loading the station list from the API.
enum LoadingState { idle, loading, loaded, error }

class RadioProvider extends ChangeNotifier {
  final AudioPlayerService _audioService = AudioPlayerService();
  final FavoritesService _favoritesService = FavoritesService();
  final RadioBrowserService _browserService = RadioBrowserService();

  // ── Station data ──────────────────────────────────────────────────────────
  List<RadioStation> _stations = swissStations; // fallback to static list
  List<RadioStation> get allStations => _stations;

  LoadingState _loadingState = LoadingState.idle;
  LoadingState get loadingState => _loadingState;

  RadioStation? _currentStation;
  RadioStation? get currentStation => _currentStation;

  // ── Playback state ─────────────────────────────────────────────────────────
  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  bool _isBuffering = false;
  bool get isLoading => _isBuffering;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // ── Favorites ──────────────────────────────────────────────────────────────
  Set<String> _favorites = {};
  Set<String> get favorites => _favorites;

  // ── Navigation ─────────────────────────────────────────────────────────────
  AppScreen _currentScreen = AppScreen.top20;
  AppScreen get currentScreen => _currentScreen;

  // ── Search ─────────────────────────────────────────────────────────────────
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _showSearch = false;
  bool get showSearch => _showSearch;

  RadioProvider() {
    _init();
  }

  Future<void> _init() async {
    // Load favorites from disk
    _favorites = await _favoritesService.loadFavorites();
    notifyListeners();

    // Load URL overrides
    final urlOverrides = await _favoritesService.loadUrlOverrides();

    // Listen to player state
    _audioService.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isBuffering =
          state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      notifyListeners();
    });

    // Fetch live station list from API
    await fetchStations(urlOverrides);
  }

  /// Fetches the station list from radio-browser.info.
  /// Falls back to the hardcoded static list on failure.
  Future<void> fetchStations([Map<String, String>? urlOverrides]) async {
    _loadingState = LoadingState.loading;
    notifyListeners();

    try {
      var apiStations = await _browserService.fetchSwissStations();

      if (apiStations.isNotEmpty) {
        // Apply any saved URL overrides
        if (urlOverrides != null && urlOverrides.isNotEmpty) {
          apiStations = apiStations.map((station) {
            if (urlOverrides.containsKey(station.id)) {
              return station.copyWith(streamUrl: urlOverrides[station.id]!);
            }
            return station;
          }).toList();
        }

        // Sort by popularity; top 20 stations get isTop20 = true
        apiStations.sort((a, b) => b.listenerCount.compareTo(a.listenerCount));
        _stations = apiStations.asMap().entries.map((entry) {
          final idx = entry.key;
          final s = entry.value;
          return (idx < 20 && s.listenerCount > 0)
              ? s.copyWith(isTop20: true)
              : s;
        }).toList();

        _loadingState = LoadingState.loaded;
      } else {
        // API returned nothing → keep static list
        _loadingState = LoadingState.error;
      }
    } catch (e) {
      // Network error → keep static list
      _loadingState = LoadingState.error;
    }

    notifyListeners();
  }

  // ── Filtered station list ──────────────────────────────────────────────────
  List<RadioStation> get displayedStations {
    List<RadioStation> filteredStations;

    switch (_currentScreen) {
      case AppScreen.top20:
        // The main list is already sorted by click count from the API
        filteredStations = _stations.where((s) => s.isTop20).toList();
        break;
      case AppScreen.favorites:
        filteredStations =
            _stations.where((s) => _favorites.contains(s.id)).toList()
              ..sort((a, b) => b.listenerCount.compareTo(a.listenerCount));
        break;
      case AppScreen.all:
        // Create a copy for sorting
        filteredStations = List.from(_stations)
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
                s.frequency.toLowerCase().contains(query),
          )
          .toList();
    }

    return filteredStations;
  }

  // ── Playback ───────────────────────────────────────────────────────────────
  Future<void> playStation(RadioStation station) async {
    _errorMessage = null;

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
    _isBuffering = true;
    _isPlaying = false;
    notifyListeners();

    try {
      await _audioService.play(
        station.streamUrl,
        id: station.id,
        title: station.name,
        logoUrl: station.logoUrl,
      );
    } catch (e) {
      _errorMessage = '⚠️ Stream nicht verfügbar: ${station.name}';
      _isBuffering = false;
      notifyListeners();
      return;
    }

    _isBuffering = false;
    notifyListeners();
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

  // ── Favorites ──────────────────────────────────────────────────────────────
  bool isFavorite(String id) => _favorites.contains(id);

  Future<void> toggleFavorite(String id) async {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }
    await _favoritesService.saveFavorites(_favorites);
    notifyListeners();
  }

  // ── URL Overrides ──────────────────────────────────────────────────────────
  /// Updates the stream URL for a station in the current session.
  void updateStationUrl(String stationId, String newUrl) {
    final stationIndex = _stations.indexWhere((s) => s.id == stationId);
    if (stationIndex != -1) {
      final oldStation = _stations[stationIndex];
      _stations[stationIndex] = oldStation.copyWith(streamUrl: newUrl);

      // If the updated station is currently playing, update it too
      if (_currentStation?.id == stationId) {
        _currentStation = _stations[stationIndex];
        // If it's also playing, restart the stream with the new URL
        if (_isPlaying || _isBuffering) {
          // Don't await this, let it run in the background
          playStation(_currentStation!);
        }
      }

      notifyListeners();
    }
  }

  /// Persists the URL override to disk.
  Future<void> saveUrlOverride(String stationId, String newUrl) async {
    await _favoritesService.saveUrlOverride(stationId, newUrl);
  }

  // ── Navigation ─────────────────────────────────────────────────────────────
  void setScreen(AppScreen screen) {
    _currentScreen = screen;
    _searchQuery = '';
    _showSearch = false;
    notifyListeners();
  }

  // ── Search ─────────────────────────────────────────────────────────────────
  void toggleSearch() {
    _showSearch = !_showSearch;
    if (!_showSearch) _searchQuery = '';
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
