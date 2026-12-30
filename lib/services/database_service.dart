import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/attendance_record.dart';

class DatabaseService {
  static const String _dbName = 'office_attendance.db';
  static const int _dbVersion = 1;
  static const String _attendanceTable = 'attendance';
  static const String _settingsTable = 'settings';

  Database? _database;
  final String? _overridePath;

  DatabaseService({this._overridePath});

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    final dbPath = _overridePath ?? p.join(await getDatabasesPath(), _dbName);
    _database = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_attendanceTable (
            date TEXT PRIMARY KEY,
            status TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE $_settingsTable (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  Future<Map<String, AttendanceRecord>> getAllRecords() async {
    final db = await database;
    final rows = await db.query(_attendanceTable, orderBy: 'date ASC');
    final map = <String, AttendanceRecord>{};
    for (final row in rows) {
      final record = AttendanceRecord.fromMap(row);
      if (record != null) {
        map[record.dateKey] = record;
      }
    }
    return map;
  }

  Future<void> upsertRecord(AttendanceRecord record) async {
    final db = await database;
    await db.insert(
      _attendanceTable,
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRecord(String dateKey) async {
    final db = await database;
    await db.delete(
      _attendanceTable,
      where: 'date = ?',
      whereArgs: [dateKey],
    );
  }

  Future<void> clearAllRecords() async {
    final db = await database;
    await db.delete(_attendanceTable);
  }

  Future<void> importBackup({
    required List<AttendanceRecord> records,
    required bool replaceExisting,
    ReminderSettings? settings,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      if (replaceExisting) {
        await txn.delete(_attendanceTable);
      }
      final batch = txn.batch();
      for (final record in records) {
        batch.insert(
          _attendanceTable,
          record.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (settings != null) {
        batch.insert(
          _settingsTable,
          {'key': 'reminder_enabled', 'value': settings.enabled ? '1' : '0'},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        batch.insert(
          _settingsTable,
          {'key': 'reminder_hour', 'value': settings.hour.toString()},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        batch.insert(
          _settingsTable,
          {'key': 'reminder_minute', 'value': settings.minute.toString()},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<ReminderSettings> getReminderSettings() async {
    final db = await database;
    final rows = await db.query(_settingsTable);
    final kv = <String, String>{};
    for (final row in rows) {
      final k = row['key'] as String?;
      final v = row['value'] as String?;
      if (k != null && v != null) {
        kv[k] = v;
      }
    }
    return ReminderSettings(
      enabled: kv['reminder_enabled'] == '1',
      hour: (int.tryParse(kv['reminder_hour'] ?? '') ?? 19).clamp(0, 23),
      minute: (int.tryParse(kv['reminder_minute'] ?? '') ?? 0).clamp(0, 59),
    );
  }

  Future<void> saveReminderSettings(ReminderSettings settings) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      batch.insert(
        _settingsTable,
        {'key': 'reminder_enabled', 'value': settings.enabled ? '1' : '0'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      batch.insert(
        _settingsTable,
        {'key': 'reminder_hour', 'value': settings.hour.toString()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      batch.insert(
        _settingsTable,
        {'key': 'reminder_minute', 'value': settings.minute.toString()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await batch.commit(noResult: true);
    });
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
