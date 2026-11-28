import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/radio_station.dart';

/// Fetches verified Swiss radio stations from the radio-browser.info public API.
/// The API only returns stations with working stream URLs (hidebroken=true).
class RadioBrowserService {
  // Use multiple mirror servers for resilience
  static const List<String> _mirrors = [
    'https://de1.api.radio-browser.info',
    'https://nl1.api.radio-browser.info',
    'https://at1.api.radio-browser.info',
  ];

  static const Duration _timeout = Duration(seconds: 10);

  /// Returns a list of Swiss radio stations sorted by click count (popularity).
  Future<List<RadioStation>> fetchSwissStations() async {
    for (final mirror in _mirrors) {
      try {
        final url = Uri.parse(
          '$mirror/json/stations/bycountrycode/CH'
          '?order=clickcount&reverse=true&limit=80&hidebroken=true',
        );

        final response = await http
            .get(url, headers: {'User-Agent': 'SuisseRadioApp/1.0'})
            .timeout(_timeout);

        if (response.statusCode == 200) {
          final List<dynamic> data =
              jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;

          final stations = data
              .map((json) => _mapToStation(json as Map<String, dynamic>))
              .where((s) => s.streamUrl.isNotEmpty && s.name.isNotEmpty)
              .toList();

          // Mark top 20 by click count
          for (int i = 0; i < stations.length; i++) {
            // isTop20 is already correct via constructor param
          }

          return stations;
        }
      } catch (_) {
        // Try next mirror
        continue;
      }
    }

    return []; // All mirrors failed – caller uses fallback
  }

  /// Searches for alternative/updated working stream URLs for a station by UUID or by Name.
  /// Ignores broken streams (hidebroken=true) and filters out [excludeUrl].
  Future<String?> findAlternativeStreamUrl({
    required String stationName,
    String? stationUuid,
    String? excludeUrl,
  }) async {
    // 1. If UUID is provided and valid UUID format, query by UUID directly
    if (stationUuid != null && stationUuid.contains('-')) {
      for (final mirror in _mirrors) {
        try {
          final url = Uri.parse('$mirror/json/stations/byuuid/$stationUuid');
          final response = await http
              .get(url, headers: {'User-Agent': 'SuisseRadioApp/1.0'})
              .timeout(_timeout);

          if (response.statusCode == 200) {
            final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
            if (data.isNotEmpty) {
              final json = data.first as Map<String, dynamic>;
              final resolved = (json['url_resolved'] as String? ?? json['url'] as String? ?? '').trim();
              if (resolved.isNotEmpty && resolved != excludeUrl) {
                return resolved;
              }
            }
          }
        } catch (_) {
          continue;
        }
      }
    }

    // 2. Query by station name in Switzerland
    final cleanName = stationName
        .replaceAll(RegExp(r'[\(\)\–\-\/].*'), '') // Strip subtitles like " - Bern" or "(Live)"
        .trim();

    for (final mirror in _mirrors) {
      try {
        final query = Uri.encodeComponent(cleanName.isNotEmpty ? cleanName : stationName);
        final url = Uri.parse(
          '$mirror/json/stations/byname/$query?countrycode=CH&order=clickcount&reverse=true&hidebroken=true',
        );

        final response = await http
            .get(url, headers: {'User-Agent': 'SuisseRadioApp/1.0'})
            .timeout(_timeout);

        if (response.statusCode == 200) {
          final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
          for (final item in data) {
            final json = item as Map<String, dynamic>;
            final candidate = (json['url_resolved'] as String? ?? json['url'] as String? ?? '').trim();
            if (candidate.isNotEmpty && candidate != excludeUrl) {
              return candidate;
            }
          }
        }
      } catch (_) {
        continue;
      }
    }

    return null;
  }

  RadioStation _mapToStation(Map<String, dynamic> json) {
    final name = (json['name'] as String? ?? '').trim();
    final stationuuid = json['stationuuid'] as String? ?? name;
    // Prefer url_resolved (already resolved/checked) over raw url
    final streamUrl =
        (json['url_resolved'] as String? ?? json['url'] as String? ?? '').trim();
    final clickcount =
        int.tryParse(json['clickcount']?.toString() ?? '0') ?? 0;
    final favicon = (json['favicon'] as String? ?? '').trim();
    final state = (json['state'] as String? ?? '').trim();
    final tags = (json['tags'] as String? ?? '').trim();

    return RadioStation(
      id: stationuuid,
      name: name,
      frequency: _extractFrequency(tags),
      city: state.isNotEmpty ? state : 'Schweiz',
      streamUrl: streamUrl,
      logoUrl: favicon.isNotEmpty ? favicon : null,
      logoColor: _colorFromName(name),
      logoText: _abbreviate(name),
      listenerCount: clickcount,
      isTop20: false, // will be decided by ranking in provider
    );
  }

  /// Extract FM frequency from tag string like "107.5 fm,pop,swiss"
  String _extractFrequency(String tags) {
    final fmMatch =
        RegExp(r'(\d{2,3}\.?\d*)\s*fm', caseSensitive: false).firstMatch(tags);
    if (fmMatch != null) return '${fmMatch.group(1)} FM';
    final amMatch =
        RegExp(r'(\d{3,4})\s*am', caseSensitive: false).firstMatch(tags);
    if (amMatch != null) return '${amMatch.group(1)} AM';
    return 'Online';
  }

  /// Create a short abbreviation for the station logo.
  String _abbreviate(String name) {
    if (name.isEmpty) return '?';
    // Remove common prefixes
    final cleaned = name
        .replaceAll(RegExp(r'[Rr]adio\s*'), '')
        .replaceAll(RegExp(r'[Ss]tation\s*'), '')
        .trim();
    final words = cleaned.split(RegExp(r'[\s\-_]+'));
    if (words.isEmpty) return name.substring(0, name.length.clamp(1, 4)).toUpperCase();
    if (words.length == 1) {
      final w = words.first;
      return w.substring(0, w.length.clamp(1, 5)).toUpperCase();
    }
    // Take first letters of first 3 words
    return words
        .take(3)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();
  }

  /// Deterministic color from station name hash.
  Color _colorFromName(String name) {
    const colors = [
      Color(0xFF1565C0),
      Color(0xFF1B5E20),
      Color(0xFFB71C1C),
      Color(0xFF4A148C),
      Color(0xFF004D40),
      Color(0xFF0277BD),
      Color(0xFFE65100),
      Color(0xFF37474F),
      Color(0xFF558B2F),
      Color(0xFF880E4F),
      Color(0xFF4E342E),
      Color(0xFF283593),
      Color(0xFF00695C),
      Color(0xFFAD1457),
      Color(0xFF4527A0),
      Color(0xFF00838F),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }
}
