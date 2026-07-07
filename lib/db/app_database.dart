import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'activity_tracker.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE activities (
            id TEXT PRIMARY KEY,
            uid TEXT NOT NULL,
            started_at INTEGER NOT NULL,
            ended_at INTEGER,
            distance_m REAL NOT NULL,
            duration_s INTEGER NOT NULL,
            avg_speed_kmh REAL NOT NULL,
            weather_desc TEXT,
            weather_temp REAL,
            synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE route_points (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            activity_id TEXT NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            ts INTEGER NOT NULL,
            FOREIGN KEY (activity_id) REFERENCES activities (id) ON DELETE CASCADE
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_route_points_activity ON route_points (activity_id)',
        );
      },
    );
  }
}
