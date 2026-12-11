import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's favorite station IDs using SharedPreferences.
class FavoritesService {
  static const String _key = 'favorite_station_ids';
  static const String _urlOverridePrefix = 'url_override_';

  Future<Set<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list.toSet();
  }

  Future<void> saveFavorites(Set<String> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, favorites.toList(growable: true));
  }

  Future<void> saveUrlOverride(String stationId, String newUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_urlOverridePrefix$stationId', newUrl);
  }

  Future<Map<String, String>> loadUrlOverrides() async {
    final prefs = await SharedPreferences.getInstance();
    final overrides = <String, String>{};

    for (final key in prefs.getKeys().where(
      (k) => k.startsWith(_urlOverridePrefix),
    )) {
      final stationId = key.substring(_urlOverridePrefix.length);
      final value = prefs.getString(key);

      if (value != null && value.trim().isNotEmpty) {
        overrides[stationId] = value;
      }
    }

    return overrides;
  }

  Future<void> clearUrlOverride(String stationId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_urlOverridePrefix$stationId');
  }

  Future<void> clearFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  // ── Screen Color Persistence ────────────────────────────────────────────────
  static const String _screenColorPrefix = 'screen_color_';

  Future<void> saveScreenColor(String screenKey, int colorValue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_screenColorPrefix$screenKey', colorValue);
  }

  Future<Map<String, int>> loadScreenColors() async {
    final prefs = await SharedPreferences.getInstance();
    final colors = <String, int>{};
    for (final key in prefs.getKeys().where((k) => k.startsWith(_screenColorPrefix))) {
      final screenKey = key.substring(_screenColorPrefix.length);
      final value = prefs.getInt(key);
      if (value != null) {
        colors[screenKey] = value;
      }
    }
    return colors;
  }

  Future<void> clearScreenColors() async {
    final prefs = await SharedPreferences.getInstance();
    final keysToRemove = prefs.getKeys().where((k) => k.startsWith(_screenColorPrefix)).toList();
    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }

  // ── Equalizer Persistence ──────────────────────────────────────────────────
  static const String _eqEnabledKey = 'eq_enabled';
  static const String _eqPresetKey = 'eq_preset';
  static const String _eqBandsKey = 'eq_bands';

  Future<void> saveEqualizerSettings({
    required bool enabled,
    required String presetName,
    required List<double> bands,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_eqEnabledKey, enabled);
    await prefs.setString(_eqPresetKey, presetName);
    await prefs.setStringList(
      _eqBandsKey,
      bands.map((b) => b.toString()).toList(),
    );
  }

  Future<Map<String, dynamic>?> loadEqualizerSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_eqEnabledKey)) return null;

    final enabled = prefs.getBool(_eqEnabledKey) ?? false;
    final presetName = prefs.getString(_eqPresetKey) ?? 'flat';
    final bandsList = prefs.getStringList(_eqBandsKey);

    List<double>? bands;
    if (bandsList != null) {
      bands = bandsList.map((s) => double.tryParse(s) ?? 0.0).toList();
    }

    return {
      'enabled': enabled,
      'preset': presetName,
      'bands': bands,
    };
  }

  // ── Recently Played Stations Persistence ───────────────────────────────────
  static const String _recentStationsKey = 'recent_station_ids';

  Future<List<String>> loadRecentStationIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentStationsKey) ?? [];
  }

  Future<void> saveRecentStationIds(List<String> stationIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentStationsKey, stationIds);
  }

  // ── Theme Mode Persistence ─────────────────────────────────────────────────
  static const String _themeModeKey = 'app_theme_mode';

  Future<String> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeModeKey) ?? 'system';
  }

  Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode);
  }
}
