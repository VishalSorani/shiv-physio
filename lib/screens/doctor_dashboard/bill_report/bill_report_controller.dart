import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/base_class/base_controller.dart';
import '../../../data/models/bill_report.dart';
import '../../../data/models/user.dart' as app_models;
import '../../../data/modules/patients_repository.dart';
import '../../../data/service/storage_service.dart';
import '../../../widgets/app_snackbar.dart';
import 'bill_report_preview_screen.dart';

/// Form state for the physiotherapy bill / report generator.
/// Same fields and behaviour as physio_report_generator.html.
class BillReportController extends BaseController {
  static const String formId = 'bill_form';
  static const String searchId = 'bill_patient_search';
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
  final searchController = TextEditingController();
  bool isHomeTreatment = false;
  String patientGender = 'M';
  DateTime? fromDate;
  DateTime? toDate;
  app_models.User? selectedPatient;

  // ── Patient search ──
  Timer? _searchDebounce;
  bool isSearching = false;
  List<app_models.User> searchResults = [];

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
    _searchDebounce?.cancel();
    for (final c in [
      doctorNameController,
      doctorQualController,
      doctorRoleController,
      clinicNameController,
      clinicAddrController,
      patientNameController,
      patientAgeController,
      diagnosisController,
      searchController,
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

  void onSearchChanged(String query) {
    _searchDebounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      searchResults = [];
      isSearching = false;
      update([searchId]);
      return;
    }
    isSearching = true;
    update([searchId]);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final results = await _patientsRepository.getPatients(
          page: 1,
          limit: 8,
          searchQuery: q,
        );
        if (searchController.text.trim() != q) return; // stale
        searchResults = results.map((p) => p.patient).toList();
      } catch (_) {
        searchResults = [];
      } finally {
        isSearching = false;
        update([searchId]);
      }
    });
  }

  /// Fill the form from an existing patient and their latest treatment plan.
  Future<void> selectPatient(app_models.User patient) async {
    selectedPatient = patient;
    searchController.clear();
    searchResults = [];
    patientNameController.text = patient.fullName ?? '';
    patientAgeController.text = patient.age?.toString() ?? '';
    patientGender = (patient.gender ?? '').toLowerCase() == 'female'
        ? 'F'
        : 'M';
    update([searchId, formId]);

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

  void clearSelectedPatient() {
    selectedPatient = null;
    update([searchId]);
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
        title: 'Already added',
        message: 'This date is already in the list',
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
        title: 'Select dates',
        message: 'Please select both From and To dates.',
      );
      return;
    }
    if (from.isAfter(to)) {
      AppSnackBar.error(
        title: 'Invalid range',
        message: 'From date must be before To date.',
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
        title: 'No new dates',
        message: 'All dates already exist or all days are excluded.',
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

  void clearDates() {
    dates.clear();
    update([datesId]);
  }

  // ── Generate ──────────────────────────────────────────────────────────────

  Future<void> generateReport() async {
    if (dates.isEmpty) {
      AppSnackBar.error(
        title: 'No sessions',
        message: 'Please add at least one session date.',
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
      if (patientNameController.text.trim().isEmpty) 'Patient Name',
      if (patientAgeController.text.trim().isEmpty) 'Age',
      if (diagnosisController.text.trim().isEmpty) 'Diagnosis',
      if (tags.isEmpty)
        'Treatments (the treatment & diagnosis line is skipped)',
    ];
    if (missing.isNotEmpty) {
      final proceed = await Get.dialog<bool>(
        AlertDialog(
          title: const Text('Some details are missing'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('These will be blank or missing on the bill:'),
              const SizedBox(height: 8),
              for (final m in missing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('•  $m'),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Fill details'),
            ),
            TextButton(
              onPressed: () => Get.back(result: true),
              child: const Text('Generate anyway'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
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
