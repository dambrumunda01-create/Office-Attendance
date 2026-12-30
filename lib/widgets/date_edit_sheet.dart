import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../controllers/attendance_controller.dart';
import '../models/attendance_record.dart';
import '../theme/app_theme.dart';
import 'status_button.dart';

Future<void> showDateEditSheet({
  required BuildContext context,
  required AttendanceController controller,
  required DateTime date,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DateEditSheet(
      controller: controller,
      date: normalizeDate(date),
    ),
  );
}

class _DateEditSheet extends StatefulWidget {
  final AttendanceController controller;
  final DateTime date;

  const _DateEditSheet({
    required this.controller,
    required this.date,
  });

  @override
  State<_DateEditSheet> createState() => _DateEditSheetState();
}

class _DateEditSheetState extends State<_DateEditSheet> {
  late final TextEditingController _noteController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.controller.recordFor(widget.date);
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final record = widget.controller.recordFor(widget.date);
        final isSunday = widget.date.weekday == DateTime.sunday;
        final canSaveNote = record != null;
        final dateHeading =
            DateFormat('EEEE, MMMM d, yyyy').format(widget.date);
        final statusSubtitle = record != null
            ? record.status.label
            : (isSunday ? 'Holiday / Sunday (Auto)' : 'Not marked yet');
        final subtitleColor = record != null
            ? record.status.buttonText
            : (isSunday ? AppColors.holidayText : AppColors.textSecondary);

        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: bottomInset + bottomSafe + 20,
          ),
          decoration: const BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: AppColors.borderMedium, width: 1),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderMedium,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('EEEE').format(widget.date).toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.tealLabel,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dateHeading,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      statusSubtitle,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (record != null) ...[
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () async {
                          await widget.controller.clearStatus(widget.date);
                          _noteController.clear();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 15),
                        label: const Text(
                          'Clear',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                StatusGrid(
                  selectedStatus: record?.status,
                  onSelect: (status) async {
                    await widget.controller.markStatus(widget.date, status);
                  },
                ),
                const SizedBox(height: 20),
                const Text.rich(
                  TextSpan(
                    text: 'Daily remarks ',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      TextSpan(
                        text: '(optional)',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteController,
                  minLines: 2,
                  maxLines: 3,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. Left early for a family event, 2 hours overtime',
                    hintStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13.5,
                    ),
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.all(14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.borderMedium),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.tealPrimary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                if (record != null && record.note.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tealPillBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.tealPrimary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.sticky_note_2_outlined,
                          size: 16,
                          color: AppColors.tealLabel,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            record.note,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      canSaveNote
                          ? Icons.check_circle_outline_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: canSaveNote
                          ? AppColors.tealLabel
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        canSaveNote
                            ? 'Tap Save note to store remarks.'
                            : 'Mark a status first to save a note.',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: (!canSaveNote || _isSaving)
                          ? null
                          : () async {
                              setState(() => _isSaving = true);
                              final saved = await widget.controller.saveNote(
                                widget.date,
                                _noteController.text,
                              );
                              if (!mounted) return;
                              setState(() => _isSaving = false);
                              if (saved && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Note saved.'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.tealButton,
                        foregroundColor: AppColors.textOnTeal,
                        disabledBackgroundColor: AppColors.tealDisabled,
                        disabledForegroundColor:
                            AppColors.textOnTeal.withValues(alpha: 0.55),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Save note',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
