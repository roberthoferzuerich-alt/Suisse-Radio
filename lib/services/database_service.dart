import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/radio_station.dart';

class DatabaseService {
  static const _databaseName = 'suisse_radio.db';
  static const _databaseVersion = 1;
  static const _tableName = 'stations';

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

  /// Seeds the database with an initial list of stations.
  /// This should only be called once on first launch.
  Future<void> seedDatabase(List<RadioStation> stations) async {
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
    final db = await instance.database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $_tableName'),
    );
    return count != null && count > 0;
  }

  /// Fetches all stations from the database.
  Future<List<RadioStation>> getStations() async {
    final db = await instance.database;
    final maps = await db.query(_tableName);
    return maps.map((json) => RadioStation.fromJson(json)).toList();
  }

  /// Updates a list of stations in the database.
  /// New stations are inserted, existing ones are replaced.
  Future<void> updateStations(List<RadioStation> stations) async {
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
    final db = await instance.database;
    await db.insert(
      _tableName,
      station.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates a single station in the database.
  Future<void> updateStation(RadioStation station) async {
    final db = await instance.database;
    await db.update(
      _tableName,
      station.toJson(),
      where: 'id = ?',
      whereArgs: [station.id],
    );
  }
}
