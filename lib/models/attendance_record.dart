import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum AttendanceStatus {
  present,
  leave,
  halfDay,
  wfh,
  holiday;

  String get dbValue => switch (this) {
        AttendanceStatus.present => 'present',
        AttendanceStatus.leave => 'leave',
        AttendanceStatus.halfDay => 'half_day',
        AttendanceStatus.wfh => 'wfh',
        AttendanceStatus.holiday => 'holiday',
      };

  String get label => switch (this) {
        AttendanceStatus.present => 'Present',
        AttendanceStatus.leave => 'Leave',
        AttendanceStatus.halfDay => 'Half-Day',
        AttendanceStatus.wfh => 'Work From Home',
        AttendanceStatus.holiday => 'Holiday / Sunday',
      };

  String get shortLabel => switch (this) {
        AttendanceStatus.present => 'Present',
        AttendanceStatus.leave => 'Leave',
        AttendanceStatus.halfDay => 'Half-Day',
        AttendanceStatus.wfh => 'WFH',
        AttendanceStatus.holiday => 'Holiday',
      };

  Color get color => switch (this) {
        AttendanceStatus.present => AppColors.present,
        AttendanceStatus.leave => AppColors.leave,
        AttendanceStatus.halfDay => AppColors.halfDay,
        AttendanceStatus.wfh => AppColors.wfh,
        AttendanceStatus.holiday => AppColors.holiday,
      };

  Color get calendarFill => switch (this) {
        AttendanceStatus.present => AppColors.present,
        AttendanceStatus.leave => AppColors.leave,
        AttendanceStatus.halfDay => AppColors.halfDay,
        AttendanceStatus.wfh => AppColors.wfh,
        AttendanceStatus.holiday => AppColors.holidayCell,
      };

  Color get calendarTextColor => switch (this) {
        AttendanceStatus.halfDay => AppColors.halfDayOnFill,
        _ => Colors.white,
      };

  Color get buttonBg => switch (this) {
        AttendanceStatus.present => AppColors.presentBtnBg,
        AttendanceStatus.leave => AppColors.leaveBtnBg,
        AttendanceStatus.halfDay => AppColors.halfDayBtnBg,
        AttendanceStatus.wfh => AppColors.wfhBtnBg,
        AttendanceStatus.holiday => AppColors.holidayBtnBg,
      };

  Color get buttonBorder => switch (this) {
        AttendanceStatus.present => AppColors.presentBtnBorder,
        AttendanceStatus.leave => AppColors.leaveBtnBorder,
        AttendanceStatus.halfDay => AppColors.halfDayBtnBorder,
        AttendanceStatus.wfh => AppColors.wfhBtnBorder,
        AttendanceStatus.holiday => AppColors.holidayBtnBorder,
      };

  Color get buttonText => switch (this) {
        AttendanceStatus.present => AppColors.presentText,
        AttendanceStatus.leave => AppColors.leaveText,
        AttendanceStatus.halfDay => AppColors.halfDayText,
        AttendanceStatus.wfh => AppColors.wfhText,
        AttendanceStatus.holiday => AppColors.holidayText,
      };

  static AttendanceStatus? fromDbValue(String? value) {
    return switch (value) {
      'present' => AttendanceStatus.present,
      'leave' => AttendanceStatus.leave,
      'half_day' => AttendanceStatus.halfDay,
      'wfh' => AttendanceStatus.wfh,
      'holiday' => AttendanceStatus.holiday,
      _ => null,
    };
  }
}

/// Formats a DateTime (local date) into a stable 'YYYY-MM-DD' SQLite key.
String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Strips time components so date comparisons are immune to DST / time drift.
DateTime normalizeDate(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime? parseDateKey(String? key) {
  if (key == null || key.length != 10) return null;
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  final dt = DateTime(y, m, d);
  if (dt.year != y || dt.month != m || dt.day != d) return null;
  return dt;
}

class AttendanceRecord {
  final String dateKey;
  final AttendanceStatus status;
  final String note;
  final String updatedAt;

  const AttendanceRecord({
    required this.dateKey,
    required this.status,
    this.note = '',
    required this.updatedAt,
  });

  AttendanceRecord copyWith({
    String? dateKey,
    AttendanceStatus? status,
    String? note,
    String? updatedAt,
  }) {
    return AttendanceRecord(
      dateKey: dateKey ?? this.dateKey,
      status: status ?? this.status,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'date': dateKey,
        'status': status.dbValue,
        'note': note,
        'updated_at': updatedAt,
      };

  Map<String, dynamic> toBackupJson() => {
        'date': dateKey,
        'status': status.dbValue,
        'note': note,
        'updatedAt': updatedAt,
      };

  static AttendanceRecord? fromMap(Map<String, Object?> map) {
    final date = map['date'] as String?;
    final status = AttendanceStatus.fromDbValue(map['status'] as String?);
    if (date == null || parseDateKey(date) == null || status == null) {
      return null;
    }
    return AttendanceRecord(
      dateKey: date,
      status: status,
      note: (map['note'] as String?) ?? '',
      updatedAt: (map['updated_at'] as String?) ??
          (map['updatedAt'] as String?) ??
          DateTime.now().toIso8601String(),
    );
  }
}

class ReminderSettings {
  final bool enabled;
  final int hour;
  final int minute;

  const ReminderSettings({
    this.enabled = false,
    this.hour = 19,
    this.minute = 0,
  });

  TimeOfDay get timeOfDay => TimeOfDay(hour: hour, minute: minute);

  ReminderSettings copyWith({bool? enabled, int? hour, int? minute}) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }

  Map<String, dynamic> toJson() => {
        'reminderEnabled': enabled,
        'reminderHour': hour,
        'reminderMinute': minute,
      };

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final rawHour = json['reminderHour'];
    final rawMinute = json['reminderMinute'];
    final hour = rawHour is int ? rawHour.clamp(0, 23) : 19;
    final minute = rawMinute is int ? rawMinute.clamp(0, 59) : 0;
    return ReminderSettings(
      enabled: json['reminderEnabled'] == true,
      hour: hour,
      minute: minute,
    );
  }
}

class MonthlySummary {
  final int year;
  final int month;
  final int workingDays;
  final int daysPresent;
  final int leavesTaken;
  final int halfDays;
  final int wfhDays;
  final int holidaysMarked;
  final int notYetMarked;

  const MonthlySummary({
    required this.year,
    required this.month,
    required this.workingDays,
    required this.daysPresent,
    required this.leavesTaken,
    required this.halfDays,
    required this.wfhDays,
    required this.holidaysMarked,
    required this.notYetMarked,
  });

  /// Computes exact monthly totals:
  /// - Working days: Mon–Sat up to [today] (or end of month for past months),
  ///   excluding dates explicitly marked Holiday / Sunday.
  /// - Not yet marked: Mon–Sat non-holiday dates up to cutoff with no DB record.
  factory MonthlySummary.compute({
    required int year,
    required int month,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime today,
  }) {
    final cleanToday = normalizeDate(today);
    final daysInMonth = DateTime(year, month + 1, 0).day;

    int cutoffDay;
    if (year < cleanToday.year ||
        (year == cleanToday.year && month < cleanToday.month)) {
      cutoffDay = daysInMonth;
    } else if (year == cleanToday.year && month == cleanToday.month) {
      cutoffDay = cleanToday.day.clamp(1, daysInMonth);
    } else {
      cutoffDay = 0;
    }

    int workingDays = 0;
    int present = 0;
    int leaves = 0;
    int halfDays = 0;
    int wfh = 0;
    int holidays = 0;
    int notYetMarked = 0;

    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final key = formatDateKey(date);
      final record = recordsByDate[key];
      final isSunday = date.weekday == DateTime.sunday;
      final isHoliday = record?.status == AttendanceStatus.holiday;

      if (record != null) {
        switch (record.status) {
          case AttendanceStatus.present:
            present++;
          case AttendanceStatus.leave:
            leaves++;
          case AttendanceStatus.halfDay:
            halfDays++;
          case AttendanceStatus.wfh:
            wfh++;
          case AttendanceStatus.holiday:
            holidays++;
        }
      }

      if (day <= cutoffDay && !isSunday && !isHoliday) {
        workingDays++;
        if (record == null) {
          notYetMarked++;
        }
      }
    }

    return MonthlySummary(
      year: year,
      month: month,
      workingDays: workingDays,
      daysPresent: present,
      leavesTaken: leaves,
      halfDays: halfDays,
      wfhDays: wfh,
      holidaysMarked: holidays,
      notYetMarked: notYetMarked,
    );
  }
}
