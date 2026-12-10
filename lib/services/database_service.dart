import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/radio_station.dart';

class DatabaseService {
  static const _databaseName = 'suisse_radio.db';
  static const _databaseVersion = 1;
  static const _tableName = 'stations';
  static const _webStorageKey = 'suisse_radio_stations_web_v1';

  DatabaseService._privateConstructor();
  static final DatabaseService instance = DatabaseService._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        streamUrl TEXT NOT NULL,
        frequency TEXT,
        city TEXT,
        logoUrl TEXT,
        logoColor INTEGER,
        logoText TEXT,
        listenerCount INTEGER,
        isTop20 INTEGER
      )
    ''');
  }

  // ── Web Persistence Helpers (SharedPreferences / localStorage) ─────────────
  Future<List<RadioStation>> _loadWebStations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => RadioStation.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveWebStations(List<RadioStation> stations) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(stations.map((s) => s.toJson()).toList());
    await prefs.setString(_webStorageKey, encoded);
  }

  /// Seeds the database with an initial list of stations.
  /// This should only be called once on first launch.
  Future<void> seedDatabase(List<RadioStation> stations) async {
    if (kIsWeb) {
      await _saveWebStations(stations);
      return;
    }
    final db = await instance.database;
    final batch = db.batch();
    for (final station in stations) {
      batch.insert(
        _tableName,
        station.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Checks if the database has any stations.
  Future<bool> hasStations() async {
    if (kIsWeb) {
      final stations = await _loadWebStations();
      return stations.isNotEmpty;
    }
    final db = await instance.database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $_tableName'),
    );
    return count != null && count > 0;
  }

  /// Fetches all stations from the database.
  Future<List<RadioStation>> getStations() async {
    if (kIsWeb) {
      return _loadWebStations();
    }
    final db = await instance.database;
    final maps = await db.query(_tableName);
    return maps.map((json) => RadioStation.fromJson(json)).toList();
  }

  /// Updates a list of stations in the database.
  /// New stations are inserted, existing ones are replaced.
  Future<void> updateStations(List<RadioStation> stations) async {
    if (kIsWeb) {
      final existing = await _loadWebStations();
      final byId = {for (final s in existing) s.id: s};
      for (final station in stations) {
        byId[station.id] = station;
      }
      await _saveWebStations(byId.values.toList());
      return;
    }
    final db = await instance.database;
    final batch = db.batch();
    for (final station in stations) {
      batch.insert(
        _tableName,
        station.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Updates a single station's URL.
  Future<void> updateStationUrl(String stationId, String newUrl) async {
    if (kIsWeb) {
      final stations = await _loadWebStations();
      final updated = stations
          .map((s) => s.id == stationId ? s.copyWith(streamUrl: newUrl) : s)
          .toList();
      await _saveWebStations(updated);
      return;
    }
    final db = await instance.database;
    await db.update(
      _tableName,
      {'streamUrl': newUrl},
      where: 'id = ?',
      whereArgs: [stationId],
    );
  }

  /// Inserts a single station into the database.
  Future<void> insertStation(RadioStation station) async {
    if (kIsWeb) {
      final stations = await _loadWebStations();
      final index = stations.indexWhere((s) => s.id == station.id);
      if (index != -1) {
        stations[index] = station;
      } else {
        stations.add(station);
      }
      await _saveWebStations(stations);
      return;
    }
    final db = await instance.database;
    await db.insert(
      _tableName,
      station.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates a single station in the database.
  Future<void> updateStation(RadioStation station) async {
    if (kIsWeb) {
      await insertStation(station);
      return;
    }
    final db = await instance.database;
    await db.update(
      _tableName,
      station.toJson(),
      where: 'id = ?',
      whereArgs: [station.id],
    );
  }
}
