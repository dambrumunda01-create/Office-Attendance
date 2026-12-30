import 'package:material_ui/material_ui.dart';
import '../models/attendance_record.dart';

class StatusButton extends StatelessWidget {
  final AttendanceStatus status;
  final bool selected;
  final VoidCallback onTap;

  const StatusButton({
    super.key,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? status.buttonBg.withValues(alpha: 1.0)
        : status.buttonBg.withValues(alpha: 0.85);
    final borderColor = selected ? status.color : status.buttonBorder;
    final borderWidth = selected ? 1.8 : 1.1;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: borderWidth),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: status.color.withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: status.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  status.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: status.buttonText,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 5),
                Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: status.color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StatusGrid extends StatelessWidget {
  final AttendanceStatus? selectedStatus;
  final ValueChanged<AttendanceStatus> onSelect;

  const StatusGrid({
    super.key,
    required this.selectedStatus,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatusButton(
                status: AttendanceStatus.present,
                selected: selectedStatus == AttendanceStatus.present,
                onTap: () => onSelect(AttendanceStatus.present),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatusButton(
                status: AttendanceStatus.leave,
                selected: selectedStatus == AttendanceStatus.leave,
                onTap: () => onSelect(AttendanceStatus.leave),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatusButton(
                status: AttendanceStatus.halfDay,
                selected: selectedStatus == AttendanceStatus.halfDay,
                onTap: () => onSelect(AttendanceStatus.halfDay),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatusButton(
                status: AttendanceStatus.wfh,
                selected: selectedStatus == AttendanceStatus.wfh,
                onTap: () => onSelect(AttendanceStatus.wfh),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatusButton(
                status: AttendanceStatus.holiday,
                selected: selectedStatus == AttendanceStatus.holiday,
                onTap: () => onSelect(AttendanceStatus.holiday),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }
}
