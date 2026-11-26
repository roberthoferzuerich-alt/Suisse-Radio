import 'package:shared_preferences/shared_preferences.dart';

/// Persists custom stream URL overrides per station ID.
class CustomUrlsService {
  static const String _prefix = 'custom_url_';

  /// Returns all saved custom URLs as a map of stationId → url.
  Future<Map<String, String>> loadCustomUrls() async {
    final prefs = await SharedPreferences.getInstance();
    final customKeys = prefs.getKeys().where((k) => k.startsWith(_prefix));
    return {
      for (final key in customKeys)
        key.substring(_prefix.length): prefs.getString(key) ?? '',
    };
  }

  /// Saves or overwrites a custom URL for the given station.
  Future<void> saveCustomUrl(String stationId, String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$stationId', url);
  }

  /// Removes a custom URL override, restoring the original.
  Future<void> removeCustomUrl(String stationId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$stationId');
  }
}
