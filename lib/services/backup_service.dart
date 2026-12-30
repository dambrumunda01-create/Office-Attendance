import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/attendance_record.dart';
import 'export_service.dart';

class ParsedBackup {
  final int schemaVersion;
  final String? exportedAt;
  final List<AttendanceRecord> records;
  final ReminderSettings? settings;

  const ParsedBackup({
    required this.schemaVersion,
    this.exportedAt,
    required this.records,
    this.settings,
  });
}

class BackupException implements Exception {
  final String message;
  const BackupException(this.message);

  @override
  String toString() => message;
}

class BackupService {
  static const int currentSchemaVersion = 1;
  final ExportService _exportService;

  BackupService({ExportService? exportService})
      : _exportService = exportService ?? ExportService();

  static String encodeBackupJson({
    required Iterable<AttendanceRecord> records,
    required ReminderSettings settings,
  }) {
    final sorted = records.toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    final payload = {
      'app': 'Office Attendance',
      'schemaVersion': currentSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'records': sorted.map((r) => r.toBackupJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static ParsedBackup decodeBackupJson(String jsonString) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (_) {
      throw const BackupException('Selected file is not valid JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupException('Backup format is invalid.');
    }

    final rawRecords = decoded['records'];
    if (rawRecords is! List) {
      throw const BackupException('Backup file is missing attendance records.');
    }

    final records = <AttendanceRecord>[];
    for (final item in rawRecords) {
      if (item is Map<String, dynamic>) {
        final parsed = AttendanceRecord.fromMap(item);
        if (parsed != null) {
          records.add(parsed);
        }
      }
    }

    ReminderSettings? settings;
    final rawSettings = decoded['settings'];
    if (rawSettings is Map<String, dynamic>) {
      settings = ReminderSettings.fromJson(rawSettings);
    }

    final version = decoded['schemaVersion'] is int
        ? decoded['schemaVersion'] as int
        : 1;

    return ParsedBackup(
      schemaVersion: version,
      exportedAt: decoded['exportedAt'] as String?,
      records: records,
      settings: settings,
    );
  }

  Future<SavedExportFile> exportBackup({
    required Iterable<AttendanceRecord> records,
    required ReminderSettings settings,
  }) async {
    final jsonString = encodeBackupJson(records: records, settings: settings);
    final stamp = formatDateKey(DateTime.now());
    final fileName = 'office_attendance_backup_$stamp.json';
    return _exportService.saveBytes(
      fileName: fileName,
      mimeType: 'application/json',
      bytes: Uint8List.fromList(utf8.encode(jsonString)),
    );
  }

  /// Opens the Android file picker so the user can choose a JSON backup file.
  /// Returns null if the user cancels the picker.
  Future<ParsedBackup?> pickAndParseBackup() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select Office Attendance Backup (.json)',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    final content = utf8.decode(bytes);
    return decodeBackupJson(content);
  }
}
