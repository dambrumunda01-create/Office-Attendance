import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:office_attendance/controllers/attendance_controller.dart';
import 'package:office_attendance/main.dart';
import 'package:office_attendance/models/attendance_record.dart';
import 'package:office_attendance/services/backup_service.dart';
import 'package:office_attendance/services/database_service.dart';
import 'package:office_attendance/services/export_service.dart';
import 'package:office_attendance/services/notification_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Map<String, AttendanceRecord> _buildScreenshotDecember2026Records() {
  final map = <String, AttendanceRecord>{};
  void put(int day, AttendanceStatus status, [String note = '']) {
    final key = '2026-12-${day.toString().padLeft(2, '0')}';
    map[key] = AttendanceRecord(
      dateKey: key,
      status: status,
      note: note,
      updatedAt: '2026-12-30T09:00:00.000',
    );
  }

  for (final d in [
    1, 2, 3, 4,
    7, 9, 10, 11, 12,
    14, 15, 16, 17, 19,
    22, 23, 24, 25, 26,
    28,
  ]) {
    put(d, AttendanceStatus.present);
  }
  put(5, AttendanceStatus.leave, 'Family function');
  put(18, AttendanceStatus.leave);
  put(8, AttendanceStatus.halfDay, 'Left early');
  put(21, AttendanceStatus.halfDay);
  return map;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('MonthlySummary calculations', () {
    test('matches exact December 2026 screenshot totals', () {
      final records = _buildScreenshotDecember2026Records();
      final summary = MonthlySummary.compute(
        year: 2026,
        month: 12,
        recordsByDate: records,
        today: DateTime(2026, 12, 30),
      );

      expect(summary.workingDays, 26);
      expect(summary.daysPresent, 20);
      expect(summary.leavesTaken, 2);
      expect(summary.halfDays, 2);
      expect(summary.wfhDays, 0);
      expect(summary.holidaysMarked, 0);
      expect(summary.notYetMarked, 2);
    });

    test('excludes manually marked holidays from working days', () {
      final records = _buildScreenshotDecember2026Records();
      records['2026-12-25'] = const AttendanceRecord(
        dateKey: '2026-12-25',
        status: AttendanceStatus.holiday,
        note: 'Christmas',
        updatedAt: '2026-12-30T09:00:00.000',
      );
      records['2026-12-29'] = const AttendanceRecord(
        dateKey: '2026-12-29',
        status: AttendanceStatus.wfh,
        note: 'Remote sprint',
        updatedAt: '2026-12-30T09:00:00.000',
      );

      final summary = MonthlySummary.compute(
        year: 2026,
        month: 12,
        recordsByDate: records,
        today: DateTime(2026, 12, 30),
      );

      expect(summary.workingDays, 25);
      expect(summary.daysPresent, 19);
      expect(summary.holidaysMarked, 1);
      expect(summary.wfhDays, 1);
      expect(summary.notYetMarked, 1);
    });
  });

  group('SQLite persistence and controller rules', () {
    late Directory tempDir;
    late DatabaseService db;
    late AttendanceController controller;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('office_attendance_test_');
      db = DatabaseService(overridePath: '${tempDir.path}/test.db');
      controller = AttendanceController(
        databaseService: db,
        reminderScheduler: const NoOpReminderScheduler(),
        clock: () => DateTime(2026, 12, 30, 10, 0),
      );
      await controller.load();
    });

    tearDown(() async {
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('blocks saving note before status is marked, saves after marking', () async {
      final today = DateTime(2026, 12, 30);
      final before = await controller.saveNote(today, 'Should not save');
      expect(before, isFalse);
      expect(controller.recordFor(today), isNull);

      await controller.markStatus(today, AttendanceStatus.present);
      final after = await controller.saveNote(today, '2 hours overtime');
      expect(after, isTrue);
      expect(controller.recordFor(today)?.note, '2 hours overtime');

      // Re-open DB to verify offline persistence.
      await db.close();
      final db2 = DatabaseService(overridePath: '${tempDir.path}/test.db');
      final loaded = await db2.getAllRecords();
      expect(loaded['2026-12-30']?.status, AttendanceStatus.present);
      expect(loaded['2026-12-30']?.note, '2 hours overtime');
      await db2.close();
    });

    test('exports valid CSV and watermark-free PDF bytes', () async {
      final records = _buildScreenshotDecember2026Records();
      final csv = ExportService.buildMonthlyCsv(
        year: 2026,
        month: 12,
        recordsByDate: records,
        today: DateTime(2026, 12, 30),
      );
      expect(csv, contains('Office Attendance Report,December 2026'));
      expect(csv, contains('Working Days (up to today),26'));
      expect(csv, contains('Days Present,20'));
      expect(csv, contains('2026-12-06,Sunday,Holiday / Sunday (Auto)'));

      final pdfBytes = await ExportService.buildMonthlyPdfBytes(
        year: 2026,
        month: 12,
        recordsByDate: records,
        today: DateTime(2026, 12, 30),
      );
      expect(pdfBytes.length, greaterThan(1000));
      // PDF magic header "%PDF-"
      expect(String.fromCharCodes(pdfBytes.sublist(0, 5)), '%PDF-');
    });

    test('JSON backup and restore roundtrip with replace & merge', () async {
      final today = DateTime(2026, 12, 30);
      await controller.markStatus(today, AttendanceStatus.wfh);
      await controller.saveNote(today, 'WFH backup test');
      await controller.setReminderTime(const TimeOfDay(hour: 20, minute: 30));

      final jsonStr = BackupService.encodeBackupJson(
        records: controller.records.values,
        settings: controller.reminderSettings,
      );
      final parsed = BackupService.decodeBackupJson(jsonStr);
      expect(parsed.records.length, 1);
      expect(parsed.settings?.hour, 20);
      expect(parsed.settings?.minute, 30);

      await controller.clearAllData();
      expect(controller.totalSavedRecords, 0);

      await controller.restoreBackup(backup: parsed, replaceExisting: true);
      expect(controller.totalSavedRecords, 1);
      expect(controller.recordFor(today)?.status, AttendanceStatus.wfh);
      expect(controller.recordFor(today)?.note, 'WFH backup test');

      expect(
        () => BackupService.decodeBackupJson('not json'),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('UI smoke test', () {
    testWidgets('renders all 4 navigation tabs cleanly', (tester) async {
      final tempDir =
          Directory.systemTemp.createTempSync('office_attendance_widget_');
      final db = DatabaseService(overridePath: '${tempDir.path}/ui.db');
      final controller = AttendanceController(
        databaseService: db,
        reminderScheduler: const NoOpReminderScheduler(),
        clock: () => DateTime(2026, 12, 30, 10, 0),
      );

      await tester.runAsync(() async {
        await controller.load();
        for (final entry in _buildScreenshotDecember2026Records().entries) {
          await db.upsertRecord(entry.value);
        }
        await controller.load();
      });

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(OfficeAttendanceApp(controller: controller));
      await tester.pumpAndSettle();

      // Home tab
      expect(find.text('Office Attendance'), findsOneWidget);
      expect(find.text('Wednesday, December 30, 2026'), findsOneWidget);
      expect(find.text('Present'), findsOneWidget);
      expect(find.text('Holiday / Sunday'), findsOneWidget);
      expect(find.text('Save note'), findsOneWidget);

      // Calendar tab
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('Work From Home'), findsOneWidget);

      // Reports tab
      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();
      expect(find.text('26'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('Download CSV'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);

      // Settings tab
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Daily Reminder'), findsOneWidget);
      expect(find.text('Backup to JSON'), findsOneWidget);
      expect(find.text('Restore from JSON'), findsOneWidget);

      await tester.runAsync(() async {
        await db.close();
      });
      tempDir.deleteSync(recursive: true);
    });
  });
}
