import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../controllers/attendance_controller.dart';
import '../models/attendance_record.dart';
import '../theme/app_theme.dart';
import '../widgets/status_button.dart';

class HomeScreen extends StatefulWidget {
  final AttendanceController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _noteController = TextEditingController();
  String _syncedDateKey = '';
  bool _isSavingNote = false;

  @override
  void initState() {
    super.initState();
    _syncNoteFieldIfNeeded(force: true);
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _noteController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    _syncNoteFieldIfNeeded();
  }

  void _syncNoteFieldIfNeeded({bool force = false}) {
    final key = formatDateKey(widget.controller.selectedDate);
    if (force || _syncedDateKey != key) {
      _syncedDateKey = key;
      final existing = widget.controller.recordFor(widget.controller.selectedDate);
      _noteController.text = existing?.note ?? '';
      _noteController.selection = TextSelection.fromPosition(
        TextPosition(offset: _noteController.text.length),
      );
    }
  }

  Future<void> _pickDate() async {
    final today = widget.controller.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.controller.selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: today,
      helpText: 'Select attendance date',
      confirmText: 'SELECT',
    );
    if (picked != null) {
      widget.controller.selectDate(picked);
    }
  }

  Future<void> _saveNote() async {
    final selected = widget.controller.selectedDate;
    setState(() => _isSavingNote = true);
    final saved = await widget.controller.saveNote(selected, _noteController.text);
    if (!mounted) return;
    setState(() => _isSavingNote = false);
    if (saved) {
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _noteController.text.trim().isEmpty
                ? 'Note cleared.'
                : 'Note saved for ${DateFormat('MMM d, yyyy').format(selected)}.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final selected = widget.controller.selectedDate;
        final today = widget.controller.today;
        final isToday = selected == today;
        final isSunday = selected.weekday == DateTime.sunday;
        final record = widget.controller.recordFor(selected);
        final canSaveNote = record != null;

        final dayUpper = DateFormat('EEEE').format(selected).toUpperCase();
        final fullDate = DateFormat('EEEE, MMMM d, yyyy').format(selected);
        final pickerText = DateFormat('MM/dd/yyyy').format(selected);

        final statusHeading = isToday ? "Today's status" : 'Selected day status';
        final statusSubtitle = record != null
            ? record.status.label
            : (isSunday ? 'Holiday / Sunday (Auto)' : 'Not marked yet');
        final subtitleColor = record != null
            ? record.status.buttonText
            : (isSunday ? AppColors.holidayText : AppColors.textSecondary);

        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayUpper,
                  style: const TextStyle(
                    color: AppColors.tealLabel,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    fullDate,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.borderSubtle,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_outlined,
                            color: AppColors.tealLabel,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Select date',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          if (!isToday)
                            InkWell(
                              onTap: () => widget.controller.selectDate(today),
                              borderRadius: BorderRadius.circular(8),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                child: Text(
                                  'Back to Today',
                                  style: TextStyle(
                                    color: AppColors.tealLabel,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppColors.inputBackground,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.borderMedium,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  pickerText,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  color: AppColors.textSecondary,
                                  size: 17,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  statusHeading,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  statusSubtitle,
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (record != null)
                            TextButton(
                              onPressed: () async {
                                await widget.controller.clearStatus(selected);
                                _noteController.clear();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Clear',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      StatusGrid(
                        selectedStatus: record?.status,
                        onSelect: (status) async {
                          await widget.controller.markStatus(selected, status);
                        },
                      ),
                      const SizedBox(height: 26),
                      const Text.rich(
                        TextSpan(
                          text: 'Daily remarks ',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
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
                      const SizedBox(height: 10),
                      TextField(
                        controller: _noteController,
                        minLines: 3,
                        maxLines: 4,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          height: 1.4,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'e.g. Left early for a family event, 2 hours overtime',
                          hintStyle: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13.5,
                          ),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          contentPadding: const EdgeInsets.all(14),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.borderMedium,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.tealPrimary,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                      if (record != null && record.note.isNotEmpty) ...[
                        const SizedBox(height: 12),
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
                              color:
                                  AppColors.tealPrimary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.sticky_note_2_outlined,
                                  size: 16,
                                  color: AppColors.tealLabel,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Saved note',
                                      style: TextStyle(
                                        color: AppColors.tealLabel,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      record.note,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13.5,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () async {
                                  _noteController.clear();
                                  await widget.controller.saveNote(selected, '');
                                },
                                tooltip: 'Delete note',
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(
                            canSaveNote
                                ? Icons.check_circle_outline_rounded
                                : Icons.info_outline_rounded,
                            size: 17,
                            color: canSaveNote
                                ? AppColors.tealLabel
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              canSaveNote
                                  ? (record.note.isNotEmpty
                                      ? 'Update text above to edit note.'
                                      : 'Add remarks and tap Save note.')
                                  : 'Mark a status first to save a note.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: (!canSaveNote || _isSavingNote)
                                ? null
                                : _saveNote,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.tealButton,
                              foregroundColor: AppColors.textOnTeal,
                              disabledBackgroundColor: AppColors.tealDisabled,
                              disabledForegroundColor:
                                  const Color(0xFF7BC4BB),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: _isSavingNote
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.textOnTeal,
                                    ),
                                  )
                                : const Text(
                                    'Save note',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
