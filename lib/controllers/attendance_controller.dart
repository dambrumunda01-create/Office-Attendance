import 'package:material_ui/material_ui.dart';

import '../models/attendance_record.dart';
import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../services/export_service.dart';
import '../services/notification_service.dart';

class AttendanceController extends ChangeNotifier {
  final DatabaseService _db;
  final ExportService _exportService;
  final BackupService _backupService;
  final ReminderScheduler _scheduler;
  final DateTime Function() _clock;

  Map<String, AttendanceRecord> _records = {};
  ReminderSettings _reminderSettings = const ReminderSettings();
  bool _isLoading = true;

  late DateTime _selectedDate;
  late DateTime _calendarMonth;
  late DateTime _reportMonth;

  AttendanceController({
    required DatabaseService databaseService,
    ExportService? exportService,
    BackupService? backupService,
    ReminderScheduler? reminderScheduler,
    DateTime Function()? clock,
  })  : _db = databaseService,
        _exportService = exportService ?? ExportService(),
        _backupService = backupService ?? BackupService(),
        _scheduler = reminderScheduler ?? NotificationService(),
        _clock = clock ?? DateTime.now {
    final now = today;
    _selectedDate = now;
    _calendarMonth = DateTime(now.year, now.month);
    _reportMonth = DateTime(now.year, now.month);
  }

  DateTime get today => normalizeDate(_clock());
  DateTime get now => _clock();
  bool get isLoading => _isLoading;

  DateTime get selectedDate => _selectedDate;
  DateTime get calendarMonth => _calendarMonth;
  DateTime get reportMonth => _reportMonth;

  ReminderSettings get reminderSettings => _reminderSettings;
  Map<String, AttendanceRecord> get records => Map.unmodifiable(_records);
  int get totalSavedRecords => _records.length;

  ExportService get exportService => _exportService;
  BackupService get backupService => _backupService;

  AttendanceRecord? recordFor(DateTime date) => _records[formatDateKey(date)];

  MonthlySummary get currentReportSummary => MonthlySummary.compute(
        year: _reportMonth.year,
        month: _reportMonth.month,
        recordsByDate: _records,
        today: today,
      );

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    _records = await _db.getAllRecords();
    _reminderSettings = await _db.getReminderSettings();
    _isLoading = false;
    notifyListeners();
    await _syncRemindersSafely();
  }

  void selectDate(DateTime date) {
    final clean = normalizeDate(date);
    final maxDate = today;
    _selectedDate = clean.isAfter(maxDate) ? maxDate : clean;
    notifyListeners();
  }

  void changeCalendarMonth(int delta) {
    _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month + delta);
    notifyListeners();
  }

  void changeReportMonth(int delta) {
    _reportMonth = DateTime(_reportMonth.year, _reportMonth.month + delta);
    notifyListeners();
  }

  Future<void> markStatus(DateTime date, AttendanceStatus status) async {
    final clean = normalizeDate(date);
    final key = formatDateKey(clean);
    final existing = _records[key];
    final record = AttendanceRecord(
      dateKey: key,
      status: status,
      note: existing?.note ?? '',
      updatedAt: now.toIso8601String(),
    );
    await _db.upsertRecord(record);
    _records[key] = record;
    notifyListeners();
    await _syncRemindersSafely();
  }

  /// Saves a note only if a status has already been marked for [date].
  /// Returns true if saved, false if no status exists yet.
  Future<bool> saveNote(DateTime date, String note) async {
    final key = formatDateKey(normalizeDate(date));
    final existing = _records[key];
    if (existing == null) return false;
    final updated = existing.copyWith(
      note: note.trim(),
      updatedAt: now.toIso8601String(),
    );
    await _db.upsertRecord(updated);
    _records[key] = updated;
    notifyListeners();
    return true;
  }

  Future<void> clearStatus(DateTime date) async {
    final key = formatDateKey(normalizeDate(date));
    await _db.deleteRecord(key);
    _records.remove(key);
    notifyListeners();
    await _syncRemindersSafely();
  }

  Future<bool> setReminderEnabled(bool enabled) async {
    if (enabled) {
      final granted = await _scheduler.requestPermission();
      if (!granted) {
        return false;
      }
    }
    _reminderSettings = _reminderSettings.copyWith(enabled: enabled);
    await _db.saveReminderSettings(_reminderSettings);
    notifyListeners();
    await _syncRemindersSafely();
    return true;
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    _reminderSettings = _reminderSettings.copyWith(
      hour: time.hour,
      minute: time.minute,
    );
    await _db.saveReminderSettings(_reminderSettings);
    notifyListeners();
    await _syncRemindersSafely();
  }

  Future<void> sendTestNotification() async {
    final granted = await _scheduler.requestPermission();
    if (!granted) {
      throw StateError('Notification permission denied.');
    }
    await _scheduler.sendTestNotification();
  }

  Future<SavedExportFile> exportMonthlyCsv() {
    return _exportService.exportMonthlyCsv(
      year: _reportMonth.year,
      month: _reportMonth.month,
      recordsByDate: _records,
      today: today,
    );
  }

  Future<SavedExportFile> exportMonthlyPdf() {
    return _exportService.exportMonthlyPdf(
      year: _reportMonth.year,
      month: _reportMonth.month,
      recordsByDate: _records,
      today: today,
    );
  }

  Future<SavedExportFile> exportJsonBackup() {
    return _backupService.exportBackup(
      records: _records.values,
      settings: _reminderSettings,
    );
  }

  Future<void> restoreBackup({
    required ParsedBackup backup,
    required bool replaceExisting,
  }) async {
    await _db.importBackup(
      records: backup.records,
      replaceExisting: replaceExisting,
      settings: backup.settings,
    );
    _records = await _db.getAllRecords();
    if (backup.settings != null) {
      _reminderSettings = backup.settings!;
    }
    notifyListeners();
    await _syncRemindersSafely();
  }

  Future<void> clearAllData() async {
    await _db.clearAllRecords();
    _records = {};
    notifyListeners();
    await _syncRemindersSafely();
  }

  Future<void> _syncRemindersSafely() async {
    try {
      await _scheduler.syncReminders(
        settings: _reminderSettings,
        recordsByDate: _records,
        now: now,
      );
    } catch (_) {
      // Never block core offline attendance operations if OS alarms fail.
    }
  }
}
