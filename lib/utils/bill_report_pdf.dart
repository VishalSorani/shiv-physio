import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/models/bill_report.dart';

/// Renders the physiotherapy bill / report as an A4 PDF.
///
/// Port of `physio_report_generator.html` (#report section). CSS sizes are
/// converted with 1px = 0.75pt; DM Sans "bold" maps to the 600 weight because
/// the HTML only loads weights up to 600, so browsers render bold at 600.
class BillReportPdf {
  BillReportPdf._();

  // Colours from the HTML report styles
  static const _navy = PdfColor.fromInt(0xFF1B4F72);
  static const _mid = PdfColor.fromInt(0xFF2471A3);
  static const _grd = PdfColor.fromInt(0xFFAED6F1);
  static const _ink = PdfColor.fromInt(0xFF111111);
  static const _grey555 = PdfColor.fromInt(0xFF555555);
  static const _grey666 = PdfColor.fromInt(0xFF666666);
  static const _grey888 = PdfColor.fromInt(0xFF888888);
  static const _cellBorder = PdfColor.fromInt(0xFFD0E8F5);
  static const _rowTint = PdfColor.fromInt(0xFFF4F9FD);

  // DM Sans natural line height (ascent + descent) in em; used to turn CSS
  // line-height values into the extra spacing the pdf package expects.
  static const double _naturalLineHeight = 1.302;
  static double _lineSpacing(double fontSize, double cssLineHeight) =>
      math.max(0, (cssLineHeight - _naturalLineHeight) * fontSize);

  static double _px(double px) => px * 0.75;

  /// Text laid out like a CSS line box: the extra leading of `line-height`
  /// is split above and below every line (the pdf package only adds it
  /// between lines).
  static pw.Widget _cssText(
    String text,
    pw.TextStyle style, {
    double lineHeight = 1.45,
    pw.TextAlign? align,
  }) {
    final extra = _lineSpacing(style.fontSize ?? 9, lineHeight);
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: extra / 2),
      child: pw.Text(
        text,
        textAlign: align,
        style: style.copyWith(lineSpacing: extra),
      ),
    );
  }

  static pw.Font? _regular;
  static pw.Font? _medium;
  static pw.Font? _semiBold;
  static pw.Font? _serif;

  static Future<void> _loadFonts() async {
    _regular ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSans-Regular.ttf'),
    );
    _medium ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSans-Medium.ttf'),
    );
    _semiBold ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSans-SemiBold.ttf'),
    );
    _serif ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DMSerifDisplay-Regular.ttf'),
    );
  }

  /// Suggested file name, e.g. `Physio_Report_ARVIND_BHAI_13-11-2026.pdf`
  static String fileName(BillReportData data) {
    final name = data.patientName.trim().isEmpty
        ? 'Patient'
        : data.patientName.trim().toUpperCase().replaceAll(
            RegExp(r'[^A-Z0-9]+'),
            '_',
          );
    final date = DateFormat('dd-MM-yyyy').format(DateTime.now());
    return 'Physio_Report_${name}_$date.pdf';
  }

  static Future<Uint8List> build(
    BillReportData data, {
    PdfPageFormat format = PdfPageFormat.a4,
  }) async {
    await _loadFonts();

    final doc = pw.Document(
      title: 'Physiotherapy Report',
      author: data.doctorName,
      creator: data.clinicName,
    );

    final theme = pw.ThemeData.withFont(base: _regular!, bold: _semiBold!)
        .copyWith(
          defaultTextStyle: pw.TextStyle(
            font: _regular,
            fontBold: _semiBold,
            fontSize: 9,
            color: _ink,
            lineSpacing: _lineSpacing(9, 1.45),
          ),
        );

    doc.addPage(
      pw.MultiPage(
        theme: theme,
        pageFormat: format.copyWith(
          // @media print padding (10mm 12mm) + browser default margin (~10mm)
          marginTop: 20 * PdfPageFormat.mm,
          marginLeft: 22 * PdfPageFormat.mm,
          marginRight: 22 * PdfPageFormat.mm,
          marginBottom: 20 * PdfPageFormat.mm,
        ),
        build: (context) => _content(data),
      ),
    );

    return doc.save();
  }

  static List<pw.Widget> _content(BillReportData d) {
    final doctorName = _or(d.doctorName, 'DR. PRADIP CHAUHAN');
    final doctorQual = _or(d.doctorQual, 'BPT, CMT, GSCPT');
    final doctorRole = _or(d.doctorRole, 'CONSULTANT PHYSIOTHERAPIST');
    final clinicName = _or(d.clinicName, 'SHIV PHYSIOTHERAPY CLINIC');
    final clinicAddr = d.clinicAddr.trim();
    final patientName = _or(d.patientName, '___________').toUpperCase();
    final diagnosis = _or(d.diagnosis, '___________');
    final price = d.pricePerSession > 0 ? d.pricePerSession : 600;
    final locationText = d.isHomeTreatment ? 'HOME' : clinicName;

    final total = d.dates.fold<int>(0, (s, x) => s + x.sessions * price);
    final totalSessions = d.totalSessions;

    final ageText = d.patientAge.trim().isNotEmpty
        ? ' AGE - ${d.patientAge.trim()} (${d.patientGender})'
        : '';

    String? dateRange;
    if (d.fromDate != null && d.toDate != null) {
      dateRange = '${_dateWords(d.fromDate!)} TO ${_dateWords(d.toDate!)}';
    }

    final declStyle = pw.TextStyle(
      fontSize: 8.8,
      lineSpacing: _lineSpacing(8.8, 1.55),
    );
    final bold = pw.TextStyle(font: _semiBold);

    final declLeading = _lineSpacing(8.8, 1.55);
    pw.Widget paragraph(List<pw.InlineSpan> spans) => pw.Padding(
      padding: pw.EdgeInsets.only(
        top: declLeading / 2,
        bottom: declLeading / 2 + _px(5),
      ),
      child: pw.RichText(
        textAlign: pw.TextAlign.justify,
        text: pw.TextSpan(style: declStyle, children: spans),
      ),
    );

    final treatmentSpans = <pw.InlineSpan>[];
    for (var i = 0; i < d.treatments.length; i++) {
      if (i > 0) treatmentSpans.add(const pw.TextSpan(text: ', '));
      treatmentSpans.add(
        pw.TextSpan(text: d.treatments[i].toUpperCase(), style: bold),
      );
    }

    return [
      // ── Doctor header ──
      pw.Center(
        child: pw.Column(
          children: [
            _cssText(
              doctorName,
              pw.TextStyle(
                font: _serif,
                fontSize: 17,
                color: _navy,
                letterSpacing: 0.17,
              ),
              lineHeight: 1.2,
              align: pw.TextAlign.center,
            ),
            pw.SizedBox(height: _px(2)),
            _cssText(
              '($doctorQual)',
              pw.TextStyle(font: _semiBold, fontSize: 10, color: _mid),
              align: pw.TextAlign.center,
            ),
            pw.SizedBox(height: _px(1)),
            _cssText(
              doctorRole,
              const pw.TextStyle(fontSize: 8.5, color: _grey555),
              align: pw.TextAlign.center,
            ),
          ],
        ),
      ),
      pw.SizedBox(height: _px(6)),
      pw.Divider(height: _px(1.5), thickness: _px(1.5), color: _navy),
      pw.SizedBox(height: _px(4)),

      // ── Clinic ──
      pw.Center(
        child: pw.Column(
          children: [
            _cssText(
              clinicName,
              pw.TextStyle(font: _semiBold, fontSize: 10, color: _navy),
              align: pw.TextAlign.center,
            ),
            if (clinicAddr.isNotEmpty) ...[
              pw.SizedBox(height: _px(1)),
              _cssText(
                clinicAddr,
                const pw.TextStyle(fontSize: 8, color: _grey666),
                align: pw.TextAlign.center,
              ),
            ],
          ],
        ),
      ),
      pw.SizedBox(height: _px(4)),
      pw.Divider(height: _px(0.7), thickness: _px(0.7), color: _grd),

      // ── Declaration ── (hr2 bottom margin collapses into this 10px)
      pw.SizedBox(height: _px(10)),
      paragraph([
        const pw.TextSpan(
          text: 'AS I AM GIVING TREATMENT OF PHYSIOTHERAPY TO ',
        ),
        pw.TextSpan(text: patientName, style: bold),
        pw.TextSpan(text: '$ageText.'),
      ]),
      if (dateRange != null)
        paragraph([
          const pw.TextSpan(
            text: 'DETAILED DESCRIPTION OF TREATMENT WAS GIVEN FROM ',
          ),
          pw.TextSpan(text: dateRange, style: bold),
          const pw.TextSpan(text: ' IN DIFFERENT SESSIONS AT '),
          pw.TextSpan(text: locationText, style: bold),
          const pw.TextSpan(text: '.'),
        ]),
      if (d.treatments.isNotEmpty)
        paragraph([
          const pw.TextSpan(text: 'THE TREATMENT IS ABOUT TO '),
          ...treatmentSpans,
          const pw.TextSpan(text: '. DIAGNOSIS: '),
          pw.TextSpan(text: diagnosis.toUpperCase(), style: bold),
          const pw.TextSpan(text: '.'),
        ]),

      // ── Fee table ── (9px top margin; 5px already given by the last <p>)
      pw.SizedBox(height: _px(9 - 5)),
      _cssText(
        'DATE WISE DESCRIPTION OF FEES PER SESSIONS ARE AS FOLLOW.',
        pw.TextStyle(font: _semiBold, fontSize: 8.5, letterSpacing: 8.5 * 0.04),
      ),
      pw.SizedBox(height: _px(5)),
      _feeTable(d.dates, price),

      // ── Totals ──
      pw.SizedBox(height: _px(8)),
      _cssText(
        'TOTAL SUM OF FEES IS RS. ${_inr(total)}/- (${numToWords(total)} ONLY)',
        pw.TextStyle(font: _semiBold, fontSize: 8.8),
      ),
      pw.SizedBox(height: _px(3)),
      _cssText(
        'RS. $price/- PER SESSION · $totalSessions TOTAL SESSION${totalSessions > 1 ? 'S' : ''}',
        pw.TextStyle(font: _semiBold, fontSize: 8.5),
      ),
      pw.SizedBox(height: _px(3)),
      _cssText('THANKS.', pw.TextStyle(font: _semiBold, fontSize: 8.5)),

      // ── Signature ──
      pw.SizedBox(height: _px(12)),
      pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Container(
          constraints: pw.BoxConstraints(minWidth: _px(160)),
          padding: pw.EdgeInsets.only(top: _px(5)),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _navy, width: _px(1)),
            ),
          ),
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              _cssText(
                doctorName,
                pw.TextStyle(font: _semiBold, fontSize: 9, color: _navy),
                align: pw.TextAlign.center,
              ),
              _cssText(
                '($doctorQual)',
                const pw.TextStyle(fontSize: 7.8, color: _grey555),
                align: pw.TextAlign.center,
              ),
              _cssText(
                doctorRole,
                const pw.TextStyle(fontSize: 7.8, color: _grey555),
                align: pw.TextAlign.center,
              ),
            ],
          ),
        ),
      ),

      // ── Footer ──
      pw.SizedBox(height: _px(8)),
      pw.Container(
        width: double.infinity,
        padding: pw.EdgeInsets.only(top: _px(5)),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            top: pw.BorderSide(color: _grd, width: _px(0.7)),
          ),
        ),
        child: _cssText(
          '$clinicName · ${clinicAddr.replaceAll('\n', ' ')}',
          const pw.TextStyle(fontSize: 7.5, color: _grey888),
          align: pw.TextAlign.center,
        ),
      ),
    ];
  }

  /// DATE | (SESS.) | FEES repeated in 3 column groups, filled column-wise.
  static pw.Widget _feeTable(List<BillSessionDate> dates, int price) {
    const pairs = 3;
    final perCol = (dates.length / pairs).ceil();
    final groups = List.generate(pairs, (i) {
      final start = math.min(i * perCol, dates.length);
      final end = math.min((i + 1) * perCol, dates.length);
      return dates.sublist(start, end);
    });
    final maxRows = groups.map((g) => g.length).fold(0, math.max);
    final hasMultiSess = dates.any((d) => d.sessions > 1);
    final colsPerGroup = hasMultiSess ? 3 : 2;

    final headerStyle = pw.TextStyle(
      font: _semiBold,
      fontSize: 7.8,
      color: PdfColors.white,
    );
    const cellStyle = pw.TextStyle(fontSize: 8);
    final headerPadding = pw.EdgeInsets.symmetric(
      vertical: _px(4),
      horizontal: _px(6),
    );
    final cellPadding = pw.EdgeInsets.symmetric(
      vertical: _px(3.5),
      horizontal: _px(6),
    );

    pw.Widget cell(String text, {bool header = false}) => pw.Padding(
      padding: header ? headerPadding : cellPadding,
      child: _cssText(
        text,
        header ? headerStyle : cellStyle,
        align: pw.TextAlign.center,
      ),
    );

    final headerCells = <pw.Widget>[];
    for (var p = 0; p < pairs; p++) {
      headerCells.add(cell('DATE', header: true));
      if (hasMultiSess) headerCells.add(cell('SESS.', header: true));
      headerCells.add(cell('FEES', header: true));
    }

    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _navy),
        children: headerCells,
      ),
    ];

    for (var r = 0; r < maxRows; r++) {
      final cells = <pw.Widget>[];
      for (var p = 0; p < pairs; p++) {
        final d = r < groups[p].length ? groups[p][r] : null;
        if (d != null) {
          cells.add(cell(formatDateShort(d.date)));
          if (hasMultiSess) {
            cells.add(cell(d.sessions > 1 ? '×${d.sessions}' : '1'));
          }
          cells.add(cell('${_inr(d.sessions * price)}/-'));
        } else {
          for (var c = 0; c < colsPerGroup; c++) {
            cells.add(cell(''));
          }
        }
      }
      rows.add(
        pw.TableRow(
          // tr:nth-child(odd) is tinted; the header is row 1, so data rows
          // at odd indices (2nd, 4th…) get the tint.
          decoration: pw.BoxDecoration(
            color: r.isOdd ? _rowTint : PdfColors.white,
          ),
          children: cells,
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _cellBorder, width: _px(0.4)),
      defaultColumnWidth: const pw.FlexColumnWidth(),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: rows,
    );
  }

  // ── Formatting helpers (same output as the HTML generator) ──

  static String _or(String value, String fallback) =>
      value.trim().isEmpty ? fallback : value.trim();

  static final NumberFormat _inrFormat = NumberFormat('#,##,##0', 'en_IN');
  static String _inr(int value) => _inrFormat.format(value);

  /// `dd/mm`
  static String formatDateShort(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

  /// `1st January 2026`
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// `1st January 2026` (no locale data needed)
  static String _dateWords(DateTime d) =>
      '${ordinal(d.day)} ${_months[d.month - 1]} ${d.year}';

  static String ordinal(int n) {
    final v = n % 100;
    if (v >= 11 && v <= 13) return '${n}th';
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }

  static const _ones = [
    '',
    'ONE',
    'TWO',
    'THREE',
    'FOUR',
    'FIVE',
    'SIX',
    'SEVEN',
    'EIGHT',
    'NINE',
    'TEN',
    'ELEVEN',
    'TWELVE',
    'THIRTEEN',
    'FOURTEEN',
    'FIFTEEN',
    'SIXTEEN',
    'SEVENTEEN',
    'EIGHTEEN',
    'NINETEEN',
  ];
  static const _tens = [
    '',
    '',
    'TWENTY',
    'THIRTY',
    'FORTY',
    'FIFTY',
    'SIXTY',
    'SEVENTY',
    'EIGHTY',
    'NINETY',
  ];

  /// Indian number words, e.g. 125600 → ONE LAKH TWENTY FIVE THOUSAND SIX HUNDRED
  static String numToWords(int n) {
    if (n == 0) return 'ZERO';
    if (n < 20) return _ones[n];
    if (n < 100) {
      return _tens[n ~/ 10] + (n % 10 != 0 ? ' ${_ones[n % 10]}' : '');
    }
    if (n < 1000) {
      return '${_ones[n ~/ 100]} HUNDRED'
          '${n % 100 != 0 ? ' AND ${numToWords(n % 100)}' : ''}';
    }
    if (n < 100000) {
      return '${numToWords(n ~/ 1000)} THOUSAND'
          '${n % 1000 != 0 ? ' ${numToWords(n % 1000)}' : ''}';
    }
    if (n < 10000000) {
      return '${numToWords(n ~/ 100000)} LAKH'
          '${n % 100000 != 0 ? ' ${numToWords(n % 100000)}' : ''}';
    }
    return '$n';
  }
}
