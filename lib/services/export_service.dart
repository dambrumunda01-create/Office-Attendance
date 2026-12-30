import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/attendance_record.dart';

class SavedExportFile {
  final String fileName;
  final String displayPath;
  final String sharePath;
  final String mimeType;

  const SavedExportFile({
    required this.fileName,
    required this.displayPath,
    required this.sharePath,
    required this.mimeType,
  });
}

class ExportService {
  static const MethodChannel _fileChannel =
      MethodChannel('com.officeattendance/files');

  /// Generates RFC-4180 escaped CSV text for the selected month.
  static String buildMonthlyCsv({
    required int year,
    required int month,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime today,
  }) {
    final summary = MonthlySummary.compute(
      year: year,
      month: month,
      recordsByDate: recordsByDate,
      today: today,
    );
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime(year, month));
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final cleanToday = normalizeDate(today);

    final buf = StringBuffer();
    buf.writeln('Office Attendance Report,${_csvEscape(monthLabel)}');
    buf.writeln('Date,Day,Status,Remarks');

    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final key = formatDateKey(date);
      final dayName = DateFormat('EEEE').format(date);
      final record = recordsByDate[key];
      final isSunday = date.weekday == DateTime.sunday;
      final isFuture = date.isAfter(cleanToday);

      String statusLabel;
      if (record != null) {
        statusLabel = record.status.label;
      } else if (isSunday) {
        statusLabel = 'Holiday / Sunday (Auto)';
      } else if (isFuture) {
        statusLabel = 'Upcoming';
      } else {
        statusLabel = 'Not marked';
      }

      final note = record?.note ?? '';
      buf.writeln(
        '${_csvEscape(key)},${_csvEscape(dayName)},${_csvEscape(statusLabel)},${_csvEscape(note)}',
      );
    }

    buf.writeln();
    buf.writeln('Summary,Count');
    buf.writeln('Working Days (up to today),${summary.workingDays}');
    buf.writeln('Days Present,${summary.daysPresent}');
    buf.writeln('Leaves Taken,${summary.leavesTaken}');
    buf.writeln('Half-Days,${summary.halfDays}');
    buf.writeln('Work From Home Days,${summary.wfhDays}');
    buf.writeln('Holidays Marked,${summary.holidaysMarked}');
    buf.writeln('Not Yet Marked,${summary.notYetMarked}');

    return buf.toString();
  }

  /// Generates a clean, watermark-free PDF report for the selected month.
  static Future<Uint8List> buildMonthlyPdfBytes({
    required int year,
    required int month,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime today,
  }) async {
    final summary = MonthlySummary.compute(
      year: year,
      month: month,
      recordsByDate: recordsByDate,
      today: today,
    );
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime(year, month));
    final generatedLabel = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final cleanToday = normalizeDate(today);

    const navy = PdfColor.fromInt(0xFF0F172A);
    const teal = PdfColor.fromInt(0xFF0D9488);
    const slateText = PdfColor.fromInt(0xFF334155);
    const muted = PdfColor.fromInt(0xFF64748B);
    const surface = PdfColor.fromInt(0xFFF1F5F9);
    const border = PdfColor.fromInt(0xFFCBD5E1);

    PdfColor statusPdfColor(AttendanceStatus? status, bool isSunday) {
      if (status != null) {
        return switch (status) {
          AttendanceStatus.present => const PdfColor.fromInt(0xFF059669),
          AttendanceStatus.leave => const PdfColor.fromInt(0xFFDC2626),
          AttendanceStatus.halfDay => const PdfColor.fromInt(0xFFD97706),
          AttendanceStatus.wfh => const PdfColor.fromInt(0xFF2563EB),
          AttendanceStatus.holiday => const PdfColor.fromInt(0xFF64748B),
        };
      }
      if (isSunday) return const PdfColor.fromInt(0xFF64748B);
      return const PdfColor.fromInt(0xFF94A3B8);
    }

    String safeAscii(String input) {
      // Standard Helvetica PDF font supports Latin-1 / ASCII reliably offline.
      return input.replaceAll(RegExp(r'[^\x20-\x7E\xA0-\xFF]'), '?');
    }

    final doc = pw.Document(
      title: 'Office Attendance - $monthLabel',
      author: 'Office Attendance',
    );

    final tableRows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: navy),
        children: [
          _pdfHeaderCell('Date'),
          _pdfHeaderCell('Day'),
          _pdfHeaderCell('Status'),
          _pdfHeaderCell('Remarks'),
        ],
      ),
    ];

    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final key = formatDateKey(date);
      final dayName = DateFormat('EEE').format(date);
      final record = recordsByDate[key];
      final isSunday = date.weekday == DateTime.sunday;
      final isFuture = date.isAfter(cleanToday);

      String statusText;
      if (record != null) {
        statusText = record.status.label;
      } else if (isSunday) {
        statusText = 'Holiday / Sunday (Auto)';
      } else if (isFuture) {
        statusText = 'Upcoming';
      } else {
        statusText = 'Not marked';
      }

      final rowBg = day.isEven ? PdfColors.white : surface;
      final stColor = statusPdfColor(record?.status, isSunday);

      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: rowBg,
            border: const pw.Border(
              bottom: pw.BorderSide(color: border, width: 0.4),
            ),
          ),
          children: [
            _pdfBodyCell(key, color: slateText),
            _pdfBodyCell(dayName, color: muted),
            _pdfBodyCell(
              statusText,
              color: stColor,
              bold: record != null,
            ),
            _pdfBodyCell(
              safeAscii(record?.note.isNotEmpty == true ? record!.note : '-'),
              color: slateText,
            ),
          ],
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Office Attendance - $monthLabel',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    pw.Text(
                      'Monthly Report',
                      style: const pw.TextStyle(fontSize: 9, color: muted),
                    ),
                  ],
                ),
              ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated $generatedLabel',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
            ],
          ),
        ),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: pw.BoxDecoration(
              color: navy,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'OFFICE ATTENDANCE',
                      style: pw.TextStyle(
                        fontSize: 9,
                        letterSpacing: 1.5,
                        fontWeight: pw.FontWeight.bold,
                        color: teal,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      monthLabel,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: pw.BoxDecoration(
                    color: teal,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    'Monthly Summary',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              _pdfStatBox(
                'WORKING DAYS',
                '${summary.workingDays}',
                navy,
                surface,
                border,
              ),
              pw.SizedBox(width: 8),
              _pdfStatBox(
                'PRESENT',
                '${summary.daysPresent}',
                const PdfColor.fromInt(0xFF059669),
                surface,
                border,
              ),
              pw.SizedBox(width: 8),
              _pdfStatBox(
                'LEAVES',
                '${summary.leavesTaken}',
                const PdfColor.fromInt(0xFFDC2626),
                surface,
                border,
              ),
              pw.SizedBox(width: 8),
              _pdfStatBox(
                'HALF-DAYS',
                '${summary.halfDays}',
                const PdfColor.fromInt(0xFFD97706),
                surface,
                border,
              ),
              pw.SizedBox(width: 8),
              _pdfStatBox(
                'WFH',
                '${summary.wfhDays}',
                const PdfColor.fromInt(0xFF2563EB),
                surface,
                border,
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Working days are counted up to today, excluding Sundays and holidays. '
            'Holidays marked: ${summary.holidaysMarked}. Not yet marked: ${summary.notYetMarked}.',
            style: const pw.TextStyle(fontSize: 8, color: muted),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            columnWidths: const {
              0: pw.FixedColumnWidth(78),
              1: pw.FixedColumnWidth(42),
              2: pw.FixedColumnWidth(135),
              3: pw.FlexColumnWidth(),
            },
            children: tableRows,
          ),
        ],
      ),
    );

    return doc.save();
  }

  Future<SavedExportFile> exportMonthlyCsv({
    required int year,
    required int month,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime today,
  }) async {
    final csv = buildMonthlyCsv(
      year: year,
      month: month,
      recordsByDate: recordsByDate,
      today: today,
    );
    final stamp = '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final fileName = 'office_attendance_$stamp.csv';
    return saveBytes(
      fileName: fileName,
      mimeType: 'text/csv',
      bytes: Uint8List.fromList(utf8.encode(csv)),
    );
  }

  Future<SavedExportFile> exportMonthlyPdf({
    required int year,
    required int month,
    required Map<String, AttendanceRecord> recordsByDate,
    required DateTime today,
  }) async {
    final bytes = await buildMonthlyPdfBytes(
      year: year,
      month: month,
      recordsByDate: recordsByDate,
      today: today,
    );
    final stamp = '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final fileName = 'office_attendance_$stamp.pdf';
    return saveBytes(
      fileName: fileName,
      mimeType: 'application/pdf',
      bytes: bytes,
    );
  }

  /// Saves bytes to Android Downloads/OfficeAttendance (via MediaStore) and
  /// stores a local copy in cache/documents so SharePlus always has a readable file.
  Future<SavedExportFile> saveBytes({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final cacheDir = await getTemporaryDirectory();
    final shareFile = File(p.join(cacheDir.path, fileName));
    await shareFile.writeAsBytes(bytes, flush: true);

    String displayPath = shareFile.path;
    if (Platform.isAndroid) {
      try {
        final result = await _fileChannel.invokeMapMethod<String, String>(
          'saveToDownloads',
          {
            'fileName': fileName,
            'mimeType': mimeType,
            'bytes': bytes,
          },
        );
        if (result != null && (result['displayPath'] ?? '').isNotEmpty) {
          displayPath = result['displayPath']!;
        }
      } on PlatformException {
        final docsDir = await getApplicationDocumentsDirectory();
        final fallback = File(p.join(docsDir.path, fileName));
        await fallback.writeAsBytes(bytes, flush: true);
        displayPath = fallback.path;
      } on MissingPluginException {
        final docsDir = await getApplicationDocumentsDirectory();
        final fallback = File(p.join(docsDir.path, fileName));
        await fallback.writeAsBytes(bytes, flush: true);
        displayPath = fallback.path;
      }
    } else {
      final docsDir = await getApplicationDocumentsDirectory();
      final out = File(p.join(docsDir.path, fileName));
      await out.writeAsBytes(bytes, flush: true);
      displayPath = out.path;
    }

    return SavedExportFile(
      fileName: fileName,
      displayPath: displayPath,
      sharePath: shareFile.path,
      mimeType: mimeType,
    );
  }

  Future<void> shareFile(SavedExportFile file) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.sharePath, mimeType: file.mimeType, name: file.fileName)],
        subject: file.fileName,
      ),
    );
  }

  static String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('"') ||
        escaped.contains('\n') ||
        escaped.contains('\r')) {
      return '"$escaped"';
    }
    return escaped;
  }

  static pw.Widget _pdfHeaderCell(String text) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5.5),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      );

  static pw.Widget _pdfBodyCell(
    String text, {
    required PdfColor color,
    bool bold = false,
  }) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3.4),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            color: color,
            fontSize: 8.2,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );

  static pw.Widget _pdfStatBox(
    String label,
    String value,
    PdfColor valueColor,
    PdfColor bg,
    PdfColor border,
  ) =>
      pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: pw.BoxDecoration(
            color: bg,
            borderRadius: pw.BorderRadius.circular(7),
            border: pw.Border.all(color: border, width: 0.6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: const pw.TextStyle(
                  fontSize: 6.8,
                  color: PdfColor.fromInt(0xFF475569),
                ),
              ),
              pw.SizedBox(height: 2.5),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: valueColor,
                ),
              ),
            ],
          ),
        ),
      );
}
