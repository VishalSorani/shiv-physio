import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/bill_report.dart';
import '/data/models/user.dart' as app_models;
import '/data/modules/patients_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/doctor_dashboard/bill_report/bill_report_preview_screen.dart';
import '/screens/doctor_dashboard/patients/patients_screen.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Form for a physiotherapy bill: patient, treatments, sessions and fee.
class BillReportController extends BaseController {
  static const String formId = 'bill_form';
  static const String tagsId = 'bill_tags';
  static const String datesId = 'bill_dates';

  // Defaults from the HTML generator
  static const String defaultDoctorName = 'DR. PRADIP CHAUHAN';
  static const String defaultDoctorQual = 'BPT, CMT, GSCPT';
  static const String defaultDoctorRole = 'CONSULTANT PHYSIOTHERAPIST';
  static const String defaultClinicName = 'SHIV PHYSIOTHERAPY CLINIC';
  static const String defaultClinicAddr =
      'Kalptaru Society, Madhuvan School Main Road, Near Radhameera Society, '
      'Satelite Chowk Morbi Road - Rajkot';
  static const int defaultPrice = 600;

  /// Quick-add chips: (label shown, value added)
  static const List<(String, String)> treatmentHints = [
    ('SQE', 'SQE'),
    ('SLR', 'SLR'),
    ('VMO', 'VMO'),
    ('LDE', 'LDE'),
    ('ATM', 'ATM'),
    ('Supine Knee Bending', 'Supine Knee Bending'),
    ('Active Assisted Exercise', 'Active Assisted Exercise'),
    ('Hip Abduction', 'Hip Abduction'),
    ('Gait Training', 'Gait Training'),
    ('High Sitting KE', 'High Sitting Knee Extension'),
    ('Progressive Strengthening', 'Progressive Strengthen Exercise'),
    ('EMS', 'Electrical Muscle Stimulator'),
    ('Ultrasound', 'Ultrasound Therapy'),
    ('TENS', 'TENS'),
    ('Hot Pack', 'Hot Pack'),
  ];

  final PatientsRepository _patientsRepository;
  final StorageService _storageService;

  /// Optional patient to pre-fill (when opened from Patient Details)
  final app_models.User? initialPatient;

  BillReportController(
    this._patientsRepository,
    this._storageService, {
    this.initialPatient,
  });

  // ── Doctor info ──
  final doctorNameController = TextEditingController();
  final doctorQualController = TextEditingController();
  final doctorRoleController = TextEditingController();
  final clinicNameController = TextEditingController();
  final clinicAddrController = TextEditingController();

  // ── Patient info ──
  final patientNameController = TextEditingController();
  final patientAgeController = TextEditingController();
  final diagnosisController = TextEditingController();
  bool isHomeTreatment = false;
  String patientGender = 'M';
  DateTime? fromDate;
  DateTime? toDate;
  app_models.User? selectedPatient;

  // ── Treatments ──
  final tagController = TextEditingController();
  final List<String> tags = [];

  // ── Sessions & fees ──
  final priceController = TextEditingController();
  bool rangeMode = false;
  DateTime? rangeFrom;
  DateTime? rangeTo;
  final Set<int> excludedWeekdays =
      {}; // DateTime.weekday values (1=Mon..7=Sun)
  final List<BillSessionDate> dates = [];

  int get totalSessions => dates.fold(0, (s, d) => s + d.sessions);

  @override
  void onInit() {
    super.onInit();
    trackScreenView('bill_report_generator');
    final saved = _storageService.getBillReportSettings() ?? {};
    doctorNameController.text =
        (saved['doctorName'] as String?) ?? defaultDoctorName;
    doctorQualController.text =
        (saved['doctorQual'] as String?) ?? defaultDoctorQual;
    doctorRoleController.text =
        (saved['doctorRole'] as String?) ?? defaultDoctorRole;
    clinicNameController.text =
        (saved['clinicName'] as String?) ?? defaultClinicName;
    clinicAddrController.text =
        (saved['clinicAddr'] as String?) ?? defaultClinicAddr;
    priceController.text = ((saved['price'] as num?)?.toInt() ?? defaultPrice)
        .toString();

    if (initialPatient != null) {
      // ignore: discarded_futures
      selectPatient(initialPatient!);
    }
  }

  @override
  void onClose() {
    for (final c in [
      doctorNameController,
      doctorQualController,
      doctorRoleController,
      clinicNameController,
      clinicAddrController,
      patientNameController,
      patientAgeController,
      diagnosisController,
      tagController,
      priceController,
    ]) {
      c.dispose();
    }
    super.onClose();
  }

  @override
  void handleNetworkChange(bool isConnected) {
    // ignore: discarded_futures
    handleNetworkChangeDefault(isConnected);
  }

  // ── Patient info ──────────────────────────────────────────────────────────

  void setHomeTreatment(bool value) {
    isHomeTreatment = value;
    update([formId]);
  }

  void setGender(String value) {
    patientGender = value;
    update([formId]);
  }

  void setFromDate(DateTime? value) {
    fromDate = value;
    update([formId]);
  }

  void setToDate(DateTime? value) {
    toDate = value;
    update([formId]);
  }

  Future<void> onPatientTap() async {
    final picked = await PatientPickerScreen.open();
    if (picked != null) await selectPatient(picked);
  }

  /// Amount of the bill as it stands.
  int get totalAmount =>
      totalSessions * (int.tryParse(priceController.text.trim()) ?? 0);

  /// Refresh the total while the fee is typed.
  void onPriceChanged(String _) => update([datesId]);

  /// Fill the form from an existing patient and their latest treatment plan.
  Future<void> selectPatient(app_models.User patient) async {
    selectedPatient = patient;
    patientNameController.text = patient.fullName ?? '';
    patientAgeController.text = patient.age?.toString() ?? '';
    patientGender = (patient.gender ?? '').toLowerCase() == 'female'
        ? 'F'
        : 'M';
    update([formId]);

    try {
      final plans = await _patientsRepository.getPatientTreatmentPlans(
        patient.id,
      );
      if (plans.isEmpty || selectedPatient?.id != patient.id) return;
      final plan = plans.firstWhere(
        (p) => p.isActive,
        orElse: () => plans.first,
      );
      if ((plan.diagnosis ?? '').trim().isNotEmpty) {
        diagnosisController.text = plan.diagnosis!.trim();
      }
      final planTags = _parseTreatments(plan.treatmentPlan);
      if (planTags.isNotEmpty) {
        tags
          ..clear()
          ..addAll(planTags);
      }
      update([formId, tagsId]);
    } catch (_) {
      // Pre-fill is a convenience; the doctor can still type everything.
    }
  }

  /// "- SQE\n- SLR\n1. Gait training" → [SQE, SLR, Gait training]
  List<String> _parseTreatments(String text) {
    final result = <String>[];
    for (final raw in text.split(RegExp(r'[\n,]'))) {
      final item = raw
          .replaceFirst(RegExp(r'^\s*([-•*–]|\d+[.)])\s*'), '')
          .trim();
      if (item.isNotEmpty && !result.contains(item)) result.add(item);
    }
    return result;
  }

  // ── Treatments ────────────────────────────────────────────────────────────

  void addTag(String value) {
    final v = value.trim();
    if (v.isEmpty || tags.contains(v)) return;
    tags.add(v);
    update([tagsId]);
  }

  void addTagFromInput() {
    final v = tagController.text.trim();
    if (v.isEmpty) return;
    addTag(v);
    tagController.clear();
  }

  void removeTag(String value) {
    tags.remove(value);
    update([tagsId]);
  }

  // ── Session dates ─────────────────────────────────────────────────────────

  void setRangeMode(bool value) {
    rangeMode = value;
    update([datesId]);
  }

  void setRangeFrom(DateTime? value) {
    rangeFrom = value;
    update([datesId]);
  }

  void setRangeTo(DateTime? value) {
    rangeTo = value;
    update([datesId]);
  }

  void toggleExcludedWeekday(int weekday) {
    if (!excludedWeekdays.remove(weekday)) excludedWeekdays.add(weekday);
    update([datesId]);
  }

  void _sortDates() => dates.sort((a, b) => a.date.compareTo(b.date));

  bool _hasDate(DateTime d) => dates.any(
    (x) =>
        x.date.year == d.year && x.date.month == d.month && x.date.day == d.day,
  );

  void addDate(DateTime date) {
    if (_hasDate(date)) {
      AppSnackBar.info(
        title: 'Already added'.tr,
        message: 'This date is already in the list'.tr,
      );
      return;
    }
    dates.add(BillSessionDate(date));
    _sortDates();
    update([datesId]);
  }

  void addDateRange() {
    final from = rangeFrom;
    final to = rangeTo;
    if (from == null || to == null) {
      AppSnackBar.error(
        title: 'Select dates'.tr,
        message: 'Please select both From and To dates.'.tr,
      );
      return;
    }
    if (from.isAfter(to)) {
      AppSnackBar.error(
        title: 'Invalid range'.tr,
        message: 'From date must be before To date.'.tr,
      );
      return;
    }
    var cur = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    var added = 0;
    while (!cur.isAfter(end)) {
      if (!excludedWeekdays.contains(cur.weekday) && !_hasDate(cur)) {
        dates.add(BillSessionDate(cur));
        added++;
      }
      cur = DateTime(cur.year, cur.month, cur.day + 1);
    }
    _sortDates();
    update([datesId]);
    if (added == 0) {
      AppSnackBar.info(
        title: 'No new dates'.tr,
        message: 'All dates already exist or all days are excluded.'.tr,
      );
    }
  }

  void removeDate(BillSessionDate d) {
    dates.remove(d);
    update([datesId]);
  }

  void changeSessions(BillSessionDate d, int delta) {
    d.sessions = (d.sessions + delta).clamp(1, 99);
    update([datesId]);
  }

  Future<void> clearDates() async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Remove all dates?'.tr,
      message: 'All @count session dates are taken off the bill.'.trParams({
        'count': '${dates.length}',
      }),
      confirmLabel: 'Remove all'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    dates.clear();
    update([datesId]);
  }

  // ── Generate ──────────────────────────────────────────────────────────────

  Future<void> generateReport() async {
    if (dates.isEmpty) {
      AppSnackBar.error(
        title: 'No sessions'.tr,
        message: 'Please add at least one session date.'.tr,
      );
      return;
    }
    // Add whatever is typed in the treatment box, like pressing "+ Add"
    addTagFromInput();

    // The "TREATMENT WAS GIVEN FROM … TO …" line needs From/To dates; use the
    // first and last session date when the doctor left them empty.
    if (fromDate == null || toDate == null) {
      fromDate ??= dates.first.date;
      toDate ??= dates.last.date;
      update([formId]);
    }

    // Warn about details that would be blank or dropped from the bill.
    final missing = <String>[
      if (patientNameController.text.trim().isEmpty) 'patient name'.tr,
      if (patientAgeController.text.trim().isEmpty) 'age'.tr,
      if (diagnosisController.text.trim().isEmpty) 'diagnosis'.tr,
      if (tags.isEmpty) 'Treatments'.tr,
    ];
    if (missing.isNotEmpty) {
      final proceed = await showAppConfirm(
        Get.context!,
        title: 'Some details are missing'.tr,
        message: 'These stay empty on the bill: @names.'.trParams({
          'names': missing.join(', '),
        }),
        confirmLabel: 'Continue anyway'.tr,
        cancelLabel: 'Fill in'.tr,
      );
      if (!proceed) return;
    }

    final price = int.tryParse(priceController.text.trim()) ?? defaultPrice;

    await _storageService.setBillReportSettings({
      'doctorName': doctorNameController.text.trim(),
      'doctorQual': doctorQualController.text.trim(),
      'doctorRole': doctorRoleController.text.trim(),
      'clinicName': clinicNameController.text.trim(),
      'clinicAddr': clinicAddrController.text.trim(),
      'price': price,
    });

    final data = BillReportData(
      doctorName: doctorNameController.text,
      doctorQual: doctorQualController.text,
      doctorRole: doctorRoleController.text,
      clinicName: clinicNameController.text,
      clinicAddr: clinicAddrController.text,
      isHomeTreatment: isHomeTreatment,
      patientName: patientNameController.text,
      patientAge: patientAgeController.text,
      patientGender: patientGender,
      diagnosis: diagnosisController.text,
      fromDate: fromDate,
      toDate: toDate,
      treatments: List.of(tags),
      pricePerSession: price,
      dates: dates
          .map((d) => BillSessionDate(d.date, sessions: d.sessions))
          .toList(),
    );

    trackAnalyticsEvent(
      'bill_report_generated',
      parameters: {
        'sessions': data.totalSessions,
        'home_treatment': isHomeTreatment ? 1 : 0,
        'from_patient': selectedPatient != null ? 1 : 0,
      },
    );

    Get.to(
      () => BillReportPreviewScreen(data: data, patientId: selectedPatient?.id),
    );
  }
}
