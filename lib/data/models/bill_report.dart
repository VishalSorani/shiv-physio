/// One treatment day on the bill, with the number of sessions given that day.
class BillSessionDate {
  final DateTime date; // date only (local, 00:00)
  int sessions;

  BillSessionDate(DateTime date, {this.sessions = 1})
    : date = DateTime(date.year, date.month, date.day);

  Map<String, dynamic> toJson() => {
    'date': _dateOnly(date),
    'sessions': sessions,
  };

  factory BillSessionDate.fromJson(Map<String, dynamic> json) =>
      BillSessionDate(
        DateTime.parse(json['date'].toString()),
        sessions: (json['sessions'] as num?)?.toInt() ?? 1,
      );
}

String _dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? _parseDate(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString());

/// Everything needed to render the physiotherapy bill / report PDF.
/// Mirrors the inputs of physio_report_generator.html.
class BillReportData {
  final String doctorName;
  final String doctorQual;
  final String doctorRole;
  final String clinicName;
  final String clinicAddr;

  final bool isHomeTreatment;
  final String patientName;
  final String patientAge;
  final String patientGender; // 'M' or 'F'
  final String diagnosis;
  final DateTime? fromDate;
  final DateTime? toDate;

  final List<String> treatments;
  final int pricePerSession;
  final List<BillSessionDate> dates;

  const BillReportData({
    required this.doctorName,
    required this.doctorQual,
    required this.doctorRole,
    required this.clinicName,
    required this.clinicAddr,
    required this.isHomeTreatment,
    required this.patientName,
    required this.patientAge,
    required this.patientGender,
    required this.diagnosis,
    required this.fromDate,
    required this.toDate,
    required this.treatments,
    required this.pricePerSession,
    required this.dates,
  });

  Map<String, dynamic> toJson() => {
    'doctor_name': doctorName,
    'doctor_qual': doctorQual,
    'doctor_role': doctorRole,
    'clinic_name': clinicName,
    'clinic_addr': clinicAddr,
    'is_home_treatment': isHomeTreatment,
    'patient_name': patientName,
    'patient_age': patientAge,
    'patient_gender': patientGender,
    'diagnosis': diagnosis,
    'from_date': fromDate == null ? null : _dateOnly(fromDate!),
    'to_date': toDate == null ? null : _dateOnly(toDate!),
    'treatments': treatments,
    'price_per_session': pricePerSession,
    'dates': dates.map((d) => d.toJson()).toList(),
  };

  factory BillReportData.fromJson(Map<String, dynamic> json) => BillReportData(
    doctorName: (json['doctor_name'] ?? '').toString(),
    doctorQual: (json['doctor_qual'] ?? '').toString(),
    doctorRole: (json['doctor_role'] ?? '').toString(),
    clinicName: (json['clinic_name'] ?? '').toString(),
    clinicAddr: (json['clinic_addr'] ?? '').toString(),
    isHomeTreatment: json['is_home_treatment'] == true,
    patientName: (json['patient_name'] ?? '').toString(),
    patientAge: (json['patient_age'] ?? '').toString(),
    patientGender: (json['patient_gender'] ?? 'M').toString(),
    diagnosis: (json['diagnosis'] ?? '').toString(),
    fromDate: _parseDate(json['from_date']),
    toDate: _parseDate(json['to_date']),
    treatments: ((json['treatments'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    pricePerSession: (json['price_per_session'] as num?)?.toInt() ?? 600,
    dates: ((json['dates'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => BillSessionDate.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );

  int get totalSessions => dates.fold(0, (sum, d) => sum + d.sessions);
  int get totalFees =>
      dates.fold(0, (sum, d) => sum + d.sessions * pricePerSession);
}
