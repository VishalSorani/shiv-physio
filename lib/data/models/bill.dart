import 'bill_report.dart';
import 'model_parsers.dart';

/// A saved physiotherapy bill (Supabase table `public.bills`).
class Bill {
  final String id;
  final String patientId;
  final String doctorId;
  final String patientName;
  final DateTime? fromDate;
  final DateTime? toDate;
  final int totalSessions;
  final int pricePerSession;
  final int totalAmount;
  final bool isHomeTreatment;
  final BillReportData? reportData;
  final String pdfUrl;
  final String? storagePath;
  final String fileName;
  final DateTime createdAt;

  const Bill({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.patientName,
    required this.fromDate,
    required this.toDate,
    required this.totalSessions,
    required this.pricePerSession,
    required this.totalAmount,
    required this.isHomeTreatment,
    required this.reportData,
    required this.pdfUrl,
    required this.storagePath,
    required this.fileName,
    required this.createdAt,
  });

  factory Bill.fromJson(Map<String, dynamic> json) {
    BillReportData? data;
    final raw = json['report_data'];
    if (raw is Map) {
      try {
        data = BillReportData.fromJson(Map<String, dynamic>.from(raw));
      } catch (_) {
        data = null;
      }
    }
    return Bill(
      id: (json['id'] ?? '').toString(),
      patientId: (json['patient_id'] ?? '').toString(),
      doctorId: (json['doctor_id'] ?? '').toString(),
      patientName: (json['patient_name'] ?? '').toString(),
      fromDate: json['from_date'] != null
          ? DateTime.tryParse(json['from_date'].toString())
          : null,
      toDate: json['to_date'] != null
          ? DateTime.tryParse(json['to_date'].toString())
          : null,
      totalSessions: (json['total_sessions'] as num?)?.toInt() ?? 0,
      pricePerSession: (json['price_per_session'] as num?)?.toInt() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toInt() ?? 0,
      isHomeTreatment: json['is_home_treatment'] == true,
      reportData: data,
      pdfUrl: (json['pdf_url'] ?? '').toString(),
      storagePath: ModelParsers.stringOrNull(json['storage_path']),
      fileName: (json['file_name'] ?? 'Physio_Report.pdf').toString(),
      createdAt: ModelParsers.dateTime(
        json['created_at'],
        fallback: DateTime.now(),
      ),
    );
  }

  /// "2 Nov – 21 Nov 2026", falling back to the first/last session date.
  String get periodLabel {
    DateTime? from = fromDate;
    DateTime? to = toDate;
    final dates = reportData?.dates ?? const [];
    if ((from == null || to == null) && dates.isNotEmpty) {
      from = dates.first.date;
      to = dates.last.date;
    }
    if (from == null || to == null) return '';
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final sameYear = from.year == to.year;
    final left =
        '${from.day} ${m[from.month - 1]}${sameYear ? '' : ' ${from.year}'}';
    final right = '${to.day} ${m[to.month - 1]} ${to.year}';
    return from == to ? right : '$left – $right';
  }
}
