import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../controllers/attendance_controller.dart';
import '../models/attendance_record.dart';
import '../theme/app_theme.dart';
import '../widgets/date_edit_sheet.dart';

class CalendarScreen extends StatelessWidget {
  final AttendanceController controller;

  const CalendarScreen({super.key, required this.controller});

  static const List<String> _weekdays = [
    'SUN',
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final month = controller.calendarMonth;
        final today = controller.today;
        final monthLabel = DateFormat('MMMM yyyy').format(month);

        final firstDay = DateTime(month.year, month.month, 1);
        final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
        // Sunday = 0, Monday = 1, ... Saturday = 6.
        final leadingBlanks = firstDay.weekday % 7;
        final totalCells = leadingBlanks + daysInMonth;
        final rowCount = (totalCells / 7).ceil();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Calendar',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap any past or current day to view or edit it.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.borderSubtle,
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => controller.changeCalendarMonth(-1),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.textPrimary,
                            size: 24,
                          ),
                        ),
                        Text(
                          monthLabel,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          onPressed: () => controller.changeCalendarMonth(1),
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textPrimary,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: _weekdays
                          .map(
                            (label) => Expanded(
                              child: Center(
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: rowCount * 7,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 7,
                        childAspectRatio: 0.88,
                      ),
                      itemBuilder: (context, index) {
                        final dayNum = index - leadingBlanks + 1;
                        if (dayNum < 1 || dayNum > daysInMonth) {
                          return const SizedBox.shrink();
                        }
                        final date = DateTime(month.year, month.month, dayNum);
                        final isToday = date == today;
                        final isFuture = date.isAfter(today);
                        final isSunday = date.weekday == DateTime.sunday;
                        final record = controller.recordFor(date);

                        final AttendanceStatus? visualStatus = record?.status ??
                            (isSunday ? AttendanceStatus.holiday : null);
                        final hasNote =
                            record != null && record.note.trim().isNotEmpty;

                        return _DayTile(
                          day: dayNum,
                          visualStatus: visualStatus,
                          isToday: isToday,
                          isFuture: isFuture,
                          hasNote: hasNote,
                          onTap: isFuture
                              ? null
                              : () => showDateEditSheet(
                                    context: context,
                                    controller: controller,
                                    date: date,
                                  ),
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 10,
                        children: [
                          _LegendItem(
                            color: AppColors.present,
                            label: 'Present',
                          ),
                          _LegendItem(
                            color: AppColors.leave,
                            label: 'Leave',
                          ),
                          _LegendItem(
                            color: AppColors.halfDay,
                            label: 'Half-Day',
                          ),
                          _LegendItem(
                            color: AppColors.wfh,
                            label: 'Work From Home',
                          ),
                          _LegendItem(
                            color: AppColors.holidayCell,
                            label: 'Holiday / Sunday',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayTile extends StatelessWidget {
  final int day;
  final AttendanceStatus? visualStatus;
  final bool isToday;
  final bool isFuture;
  final bool hasNote;
  final VoidCallback? onTap;

  const _DayTile({
    required this.day,
    required this.visualStatus,
    required this.isToday,
    required this.isFuture,
    required this.hasNote,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasStatusFill = visualStatus != null && (!isFuture || visualStatus == AttendanceStatus.holiday);

    final Color bgColor;
    final Color textColor;
    final Color? dotColor;

    if (isFuture && visualStatus != AttendanceStatus.holiday) {
      bgColor = Colors.transparent;
      textColor = AppColors.textFutureDay;
      dotColor = null;
    } else if (hasStatusFill && visualStatus != null) {
      bgColor = isFuture && visualStatus == AttendanceStatus.holiday
          ? AppColors.holidayCell.withValues(alpha: 0.35)
          : visualStatus!.calendarFill;
      textColor = isFuture
          ? AppColors.textSecondary
          : visualStatus!.calendarTextColor;
      dotColor = isFuture
          ? null
          : (visualStatus == AttendanceStatus.halfDay
              ? AppColors.halfDayOnFill.withValues(alpha: 0.7)
              : Colors.white.withValues(alpha: 0.85));
    } else {
      bgColor = AppColors.unmarkedCell;
      textColor = AppColors.textPrimary;
      dotColor = null;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: isToday
                ? Border.all(
                    color: AppColors.tealPrimary,
                    width: 2,
                  )
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$day',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13.5,
                      fontWeight: hasStatusFill || isToday
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                  if (dotColor != null) ...[
                    const SizedBox(height: 3),
                    Container(
                      width: 4.5,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              if (hasNote)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: visualStatus == AttendanceStatus.halfDay
                          ? AppColors.halfDayOnFill
                          : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.black26,
                        width: 0.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
