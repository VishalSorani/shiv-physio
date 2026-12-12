import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/models/appointment.dart';
import '../data/models/enums.dart';
import '../data/models/exercise.dart';
import '../data/models/treatment_plan.dart';
import '../data/models/user.dart';

/// Everything that goes into a patient's case report.
class CaseReportData {
  final User patient;

  /// All visits of the patient, any order.
  final List<Appointment> visits;

  /// All plans, newest first.
  final List<TreatmentPlan> plans;
  final List<ExerciseAssignment> exercises;
  final List<ExerciseLog> exerciseLogs;

  final String doctorName;
  final String doctorQualifications;
  final String doctorRole;
  final String clinicName;
  final String clinicAddress;
  final String clinicPhone;

  final bool includeSessionNotes;
  final bool includeExercises;
  final bool includePrivateNotes;

  const CaseReportData({
    required this.patient,
    required this.visits,
    required this.plans,
    required this.exercises,
    required this.exerciseLogs,
    required this.doctorName,
    required this.doctorQualifications,
    required this.doctorRole,
    required this.clinicName,
    required this.clinicAddress,
    required this.clinicPhone,
    this.includeSessionNotes = true,
    this.includeExercises = true,
    this.includePrivateNotes = false,
  });

  TreatmentPlan? get mainPlan =>
      plans.where((p) => p.isActive).firstOrNull ?? plans.firstOrNull;

  /// Visits that happened, oldest first.
  List<Appointment> get attended =>
      visits.where((v) => v.status == AppointmentStatus.completed).toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));

  List<Appointment> get missed =>
      visits.where((v) => v.status == AppointmentStatus.noShow).toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));
}

/// A4 case report of one patient, in English like the bill.
class CaseReportPdf {
  CaseReportPdf._();

  static const _navy = PdfColor.fromInt(0xFF0F4C5C);
  static const _soft = PdfColor.fromInt(0xFFE3EEF0);
  static const _line = PdfColor.fromInt(0xFFD5E1E4);
  static const _ink = PdfColor.fromInt(0xFF0E2229);
  static const _muted = PdfColor.fromInt(0xFF54666C);
  static const _rowTint = PdfColor.fromInt(0xFFF5F8F9);

  static pw.Font? _regular;
  static pw.Font? _medium;
  static pw.Font? _bold;
  static pw.Font? _serif;
  static pw.Font? _gujarati;
  static bool _triedGujarati = false;

  static Future<void> _loadFonts() async {
    _regular ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSans-Regular.ttf'),
    );
    _medium ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSans-Medium.ttf'),
    );
    _bold ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSans-SemiBold.ttf'),
    );
    _serif ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSerifDisplay-Regular.ttf'),
    );
    // Letters for Gujarati names or notes; needs the internet the first time
    if (!_triedGujarati) {
      _triedGujarati = true;
      try {
        _gujarati = await PdfGoogleFonts.notoSansGujaratiRegular().timeout(
          const Duration(seconds: 8),
        );
      } catch (_) {
        _gujarati = null;
      }
    }
  }

  // The report is in English, so its dates are too, whatever the app language
  static final _date = DateFormat('d MMM yyyy', 'en_US');
  static final _time = DateFormat('h:mm a', 'en_US');
  static String _d(DateTime d) => _date.format(d.toLocal());

  /// e.g. `Case_Report_ARVIND_BHAI_13-12-2026.pdf`
  static String fileName(User patient) {
    final name = (patient.fullName ?? 'Patient')
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_');
    final date = DateFormat('dd-MM-yyyy', 'en_US').format(DateTime.now());
    return 'Case_Report_${name.isEmpty ? 'PATIENT' : name}_$date.pdf';
  }

  static Future<Uint8List> build(
    CaseReportData data, {
    PdfPageFormat format = PdfPageFormat.a4,
  }) async {
    await _loadFonts();
    final fallback = [?_gujarati];
    final doc = pw.Document(
      title: 'Physiotherapy Case Report',
      author: data.doctorName,
      creator: data.clinicName,
    );
    final theme =
        pw.ThemeData.withFont(
          base: _regular!,
          bold: _bold!,
          fontFallback: fallback,
        ).copyWith(
          defaultTextStyle: pw.TextStyle(
            font: _regular,
            fontBold: _bold,
            fontSize: 9.5,
            color: _ink,
            lineSpacing: 2,
            fontFallback: fallback,
          ),
        );
    doc.addPage(
      pw.MultiPage(
        theme: theme,
        pageFormat: format.copyWith(
          marginTop: 16 * PdfPageFormat.mm,
          marginBottom: 14 * PdfPageFormat.mm,
          marginLeft: 16 * PdfPageFormat.mm,
          marginRight: 16 * PdfPageFormat.mm,
        ),
        header: (context) => context.pageNumber == 1
            ? _letterhead(data)
            : pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.only(bottom: 6),
                margin: const pw.EdgeInsets.only(bottom: 10),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: _line)),
                ),
                child: pw.Text(
                  'Case report · ${data.patient.fullName ?? 'Patient'}',
                  style: pw.TextStyle(
                    font: _medium,
                    color: _muted,
                    fontSize: 8.5,
                  ),
                ),
              ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  '${data.clinicName} · Report date ${_d(DateTime.now())}',
                  style: const pw.TextStyle(color: _muted, fontSize: 7.5),
                ),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(color: _muted, fontSize: 7.5),
              ),
            ],
          ),
        ),
        build: (context) => _keepHeadings(_content(data)),
      ),
    );
    return doc.save();
  }

  // --- Building blocks ---

  static pw.Widget _letterhead(CaseReportData d) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  d.doctorName,
                  style: pw.TextStyle(font: _serif, fontSize: 18, color: _navy),
                ),
                if (d.doctorQualifications.isNotEmpty)
                  pw.Text(
                    d.doctorQualifications,
                    style: pw.TextStyle(
                      font: _bold,
                      fontSize: 9.5,
                      color: _navy,
                    ),
                  ),
                if (d.doctorRole.isNotEmpty)
                  pw.Text(
                    d.doctorRole,
                    style: const pw.TextStyle(fontSize: 8.5, color: _muted),
                  ),
              ],
            ),
          ),
          pw.SizedBox(width: 16),
          pw.Container(
            width: 210,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  d.clinicName,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    font: _bold,
                    fontSize: 10.5,
                    color: _navy,
                  ),
                ),
                if (d.clinicAddress.isNotEmpty)
                  pw.Text(
                    d.clinicAddress,
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 8, color: _muted),
                  ),
                if (d.clinicPhone.isNotEmpty)
                  pw.Text(
                    'Phone: ${d.clinicPhone}',
                    style: const pw.TextStyle(fontSize: 8, color: _muted),
                  ),
              ],
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 10),
      pw.Container(height: 2, color: _navy),
      pw.SizedBox(height: 12),
      pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              'PHYSIOTHERAPY CASE REPORT',
              style: pw.TextStyle(
                font: _bold,
                fontSize: 14,
                color: _navy,
                letterSpacing: 1,
              ),
            ),
          ),
          pw.Text(
            'Date: ${_d(DateTime.now())}',
            style: pw.TextStyle(font: _medium, fontSize: 9),
          ),
        ],
      ),
      pw.SizedBox(height: 12),
    ],
  );

  /// Section headings and how many rows each table has, so a heading
  /// never sits alone at the bottom of a page.
  static final _headings = Expando<bool>();
  static final _tableRows = Expando<int>();

  /// Joins a heading to a short table after it, so both move to the next
  /// page together. Long tables still flow over pages on their own.
  static List<pw.Widget> _keepHeadings(List<pw.Widget> widgets) {
    final out = <pw.Widget>[];
    for (var i = 0; i < widgets.length; i++) {
      final w = widgets[i];
      final next = i + 1 < widgets.length ? widgets[i + 1] : null;
      final rows = next == null ? null : _tableRows[next];
      if (_headings[w] == true && rows != null && rows <= 6) {
        out.add(
          pw.Inseparable(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [w, next!],
            ),
          ),
        );
        i++;
      } else {
        out.add(w);
      }
    }
    return out;
  }

  static pw.Widget _heading(String text) {
    final w = _headingBox(text);
    _headings[w] = true;
    return w;
  }

  static pw.Widget _headingBox(String text) => pw.Container(
    margin: const pw.EdgeInsets.only(top: 14, bottom: 6),
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: const pw.BoxDecoration(
      color: _soft,
      borderRadius: pw.BorderRadius.all(pw.Radius.circular(3)),
    ),
    child: pw.Text(
      text.toUpperCase(),
      style: pw.TextStyle(
        font: _bold,
        fontSize: 9.5,
        color: _navy,
        letterSpacing: 0.6,
      ),
    ),
  );

  /// Label and value pairs in two columns.
  static pw.Widget _facts(List<(String, String)> facts) {
    final shown = facts.where((f) => f.$2.trim().isNotEmpty).toList();
    final rows = <pw.TableRow>[];
    for (var i = 0; i < shown.length; i += 2) {
      pw.Widget cell((String, String)? f) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: f == null
            ? pw.SizedBox()
            : pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    f.$1,
                    style: const pw.TextStyle(fontSize: 7.5, color: _muted),
                  ),
                  pw.Text(f.$2, style: pw.TextStyle(font: _medium)),
                ],
              ),
      );
      rows.add(
        pw.TableRow(
          children: [
            cell(shown[i]),
            cell(i + 1 < shown.length ? shown[i + 1] : null),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: const {0: pw.FlexColumnWidth(), 1: pw.FlexColumnWidth()},
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      ),
      children: rows,
    );
  }

  /// A labelled paragraph.
  static pw.Widget _block(String label, String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return pw.SizedBox();
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6, left: 6, right: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 7.5, color: _muted),
          ),
          pw.SizedBox(height: 1),
          pw.Text(text),
        ],
      ),
    );
  }

  static pw.Widget _table(
    List<String> headers,
    List<List<String>> rows, {
    Map<int, pw.TableColumnWidth>? widths,
  }) {
    final t = _tableBox(headers, rows, widths: widths);
    _tableRows[t] = rows.length;
    return t;
  }

  static pw.Widget _tableBox(
    List<String> headers,
    List<List<String>> rows, {
    Map<int, pw.TableColumnWidth>? widths,
  }) => pw.TableHelper.fromTextArray(
    headers: headers,
    data: rows,
    columnWidths: widths,
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      bottom: pw.BorderSide(color: _line, width: 0.5),
    ),
    headerDecoration: const pw.BoxDecoration(color: _navy),
    headerStyle: pw.TextStyle(
      font: _bold,
      color: PdfColors.white,
      fontSize: 8.5,
    ),
    cellStyle: const pw.TextStyle(fontSize: 8.5),
    oddRowDecoration: const pw.BoxDecoration(color: _rowTint),
    cellAlignment: pw.Alignment.centerLeft,
    headerAlignment: pw.Alignment.centerLeft,
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
  );

  static String _gender(String? g) => switch (g?.toLowerCase()) {
    'male' => 'Male',
    'female' => 'Female',
    'other' => 'Other',
    _ => '',
  };

  static String _dosage(ExerciseAssignment e) => [
    '${e.sets} ${e.sets == 1 ? 'set' : 'sets'} × ${e.reps} ${e.reps == 1 ? 'rep' : 'reps'}',
    if (e.holdSeconds > 0) 'hold ${e.holdSeconds} s',
    e.perDay == 1 ? 'once a day' : '${e.perDay}× a day',
  ].join(', ');

  static final _painPattern = RegExp(r'Pain (\d{1,2})/10');

  static int? _painOf(Appointment v) {
    final match = _painPattern.firstMatch(v.doctorNote ?? '');
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  // --- The report ---

  static List<pw.Widget> _content(CaseReportData d) {
    final p = d.patient;
    final plan = d.mainPlan;
    final attended = d.attended;
    final missed = d.missed;
    final ageGender = [
      if (p.age != null) '${p.age} years',
      _gender(p.gender),
    ].where((s) => s.isNotEmpty).join(' / ');

    final widgets = <pw.Widget>[
      _heading('Patient details'),
      _facts([
        ('Name', p.fullName ?? ''),
        ('Age / Gender', ageGender),
        ('Mobile', p.phone ?? ''),
        ('Email', p.email ?? ''),
        ('Address', p.address ?? ''),
        ('Registered on', _d(p.createdAt)),
        if (attended.isNotEmpty) ('First visit', _d(attended.first.startAt)),
        if (attended.isNotEmpty) ('Last visit', _d(attended.last.startAt)),
      ]),
    ];

    // Assessment and plan
    if (plan != null) {
      final planned = plan.plannedSessions;
      final done = plan.sessionsDone(d.visits);
      widgets.addAll([
        _heading('Clinical assessment'),
        _block('Diagnosis', plan.diagnosis),
        _block(
          'Medical history',
          (plan.medicalConditions ?? [])
              .where((c) => c.trim().isNotEmpty)
              .join(', '),
        ),
        _block('Treatment goals', plan.treatmentGoals),
        _heading('Treatment plan'),
        _block('Treatment given', plan.treatmentPlan),
        _facts([
          (
            'Schedule',
            [
              if (plan.frequencyPerWeek != null)
                '${plan.frequencyPerWeek} sessions a week',
              if (plan.durationWeeks != null) 'for ${plan.durationWeeks} weeks',
            ].join(' '),
          ),
          ('Status', _capital(plan.status)),
          ('Started on', _d(plan.startDay)),
          if (plan.expectedEnd != null) ('Expected end', _d(plan.expectedEnd!)),
          ('Sessions done', planned == null ? '$done' : '$done of $planned'),
        ]),
      ]);
    } else {
      widgets.addAll([
        _heading('Treatment plan'),
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            'No treatment plan has been written yet.',
            style: const pw.TextStyle(color: _muted),
          ),
        ),
      ]);
    }

    // Attendance
    final total = attended.length + missed.length;
    widgets.addAll([
      _heading('Attendance'),
      _facts([
        ('Sessions attended', '${attended.length}'),
        ('Sessions missed', '${missed.length}'),
        if (total > 0)
          ('Attendance rate', '${(attended.length * 100 / total).round()}%'),
      ]),
    ]);
    final months = <DateTime, (int, int)>{};
    for (final v in [...attended, ...missed]) {
      final local = v.startAt.toLocal();
      final key = DateTime(local.year, local.month);
      final (came, miss) = months[key] ?? (0, 0);
      months[key] = v.status == AppointmentStatus.completed
          ? (came + 1, miss)
          : (came, miss + 1);
    }
    if (months.isNotEmpty) {
      final keys = months.keys.toList()..sort();
      widgets.addAll([
        pw.SizedBox(height: 6),
        _table(
          ['Month', 'Attended', 'Missed', 'Dates attended'],
          [
            for (final k in keys)
              [
                DateFormat('MMMM yyyy', 'en_US').format(k),
                '${months[k]!.$1}',
                '${months[k]!.$2}',
                attended
                    .where((v) {
                      final l = v.startAt.toLocal();
                      return l.year == k.year && l.month == k.month;
                    })
                    .map((v) => '${v.startAt.toLocal().day}')
                    .join(', '),
              ],
          ],
          widths: {
            0: const pw.FlexColumnWidth(2.2),
            1: const pw.FlexColumnWidth(1.2),
            2: const pw.FlexColumnWidth(1.1),
            3: const pw.FlexColumnWidth(5),
          },
        ),
      ]);
    }

    // Pain
    final pains = [
      for (final v in attended)
        if (_painOf(v) case final pain?) (v, pain),
    ];
    if (pains.length >= 2) {
      final (firstVisit, firstPain) = pains.first;
      final (lastVisit, lastPain) = pains.last;
      final change = firstPain - lastPain;
      widgets.addAll([
        _heading('Pain progress (0 = no pain, 10 = worst)'),
        _facts([
          ('First recorded', '$firstPain/10 on ${_d(firstVisit.startAt)}'),
          ('Latest', '$lastPain/10 on ${_d(lastVisit.startAt)}'),
          (
            'Change',
            change > 0
                ? 'Better by $change points'
                : change < 0
                ? 'Worse by ${-change} points'
                : 'No change',
          ),
        ]),
      ]);
    }

    // Session notes
    final notes = attended
        .where((v) => v.doctorNote?.trim().isNotEmpty ?? false)
        .toList();
    if (d.includeSessionNotes && notes.isNotEmpty) {
      widgets.addAll([
        _heading('Session notes'),
        _table(
          ['#', 'Date', 'Time', 'Notes'],
          [
            for (final (i, v) in notes.indexed)
              [
                '${i + 1}',
                _d(v.startAt),
                _time.format(v.startAt.toLocal()),
                v.doctorNote!.trim(),
              ],
          ],
          widths: {
            0: const pw.FixedColumnWidth(22),
            1: const pw.FixedColumnWidth(66),
            2: const pw.FixedColumnWidth(50),
            3: const pw.FlexColumnWidth(),
          },
        ),
      ]);
    }

    // Home exercises
    if (d.includeExercises && d.exercises.isNotEmpty) {
      final from = DateTime.now().subtract(const Duration(days: 30));
      widgets.addAll([
        _heading('Home exercise programme'),
        _table(
          ['Exercise', 'Dosage', 'From', 'Days done*'],
          [
            for (final e in d.exercises)
              [
                [
                  e.name,
                  if (e.note?.trim().isNotEmpty ?? false) e.note!.trim(),
                ].join('\n'),
                _dosage(e),
                [
                  _d(e.startDate),
                  if (e.endDate != null) 'to ${_d(e.endDate!)}',
                ].join('\n'),
                '${d.exerciseLogs.where((l) => l.assignmentId == e.id && l.date.isAfter(from)).length}',
              ],
          ],
          widths: {
            0: const pw.FlexColumnWidth(3),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FlexColumnWidth(2),
            3: const pw.FlexColumnWidth(1.2),
          },
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3, left: 6),
          child: pw.Text(
            '* Days in the last 30 days the patient marked the exercise as done in the app.',
            style: const pw.TextStyle(fontSize: 7.5, color: _muted),
          ),
        ),
      ]);
    }

    // Earlier plans
    final others = d.plans.where((p) => p.id != plan?.id).toList();
    if (others.isNotEmpty) {
      widgets.addAll([
        _heading('Earlier treatment plans'),
        _table(
          ['Started', 'Diagnosis', 'Treatment', 'Status'],
          [
            for (final o in others)
              [
                _d(o.startDay),
                o.diagnosis ?? '',
                o.treatmentPlan,
                _capital(o.status),
              ],
          ],
        ),
      ]);
    }

    if (d.includePrivateNotes && (plan?.notes?.trim().isNotEmpty ?? false)) {
      widgets.addAll([
        _heading("Doctor's notes"),
        _block('Notes', plan!.notes),
      ]);
    }

    // Signature
    widgets.addAll([
      pw.SizedBox(height: 36),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Container(width: 170, height: 0.8, color: _ink),
              pw.SizedBox(height: 4),
              pw.Text(d.doctorName, style: pw.TextStyle(font: _bold)),
              if (d.doctorRole.isNotEmpty)
                pw.Text(
                  d.doctorRole,
                  style: const pw.TextStyle(fontSize: 8, color: _muted),
                ),
            ],
          ),
        ],
      ),
    ]);
    return widgets;
  }

  static String _capital(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}
