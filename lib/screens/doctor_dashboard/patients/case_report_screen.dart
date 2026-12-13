import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';

import '/data/models/appointment.dart';
import '/data/models/exercise.dart';
import '/data/models/treatment_plan.dart';
import '/data/models/user.dart';
import '/data/modules/exercise_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/doctor_dashboard/bill_report/bill_report_controller.dart';
import '/utils/case_report_pdf.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Case report of one patient: details, plan, attendance, notes and
/// exercises, as a PDF to share or print. Always in English, like the PDF,
/// whatever the app language.
class CaseReportScreen extends StatefulWidget {
  final User patient;
  final List<Appointment> visits;
  final List<TreatmentPlan> plans;
  final List<ExerciseAssignment> exercises;

  const CaseReportScreen({
    super.key,
    required this.patient,
    required this.visits,
    required this.plans,
    required this.exercises,
  });

  @override
  State<CaseReportScreen> createState() => _CaseReportScreenState();
}

class _CaseReportScreenState extends State<CaseReportScreen> {
  bool _sessionNotes = true;
  bool _exercises = true;
  bool _privateNotes = false;
  List<ExerciseLog> _logs = [];
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    if (widget.exercises.isNotEmpty) {
      try {
        _logs = await Get.find<ExerciseRepository>().getLogs(
          widget.patient.id,
          from: DateUtils.addDaysToDate(
            DateUtils.dateOnly(DateTime.now()),
            -30,
          ),
        );
      } catch (_) {
        // Logged by the repository; the report shows 0 days done
      }
    }
    if (mounted) setState(() => _ready = true);
  }

  CaseReportData get _data {
    final storage = Get.find<StorageService>();
    final saved = storage.getBillReportSettings() ?? {};
    final doctor = storage.getUser();
    String pick(String? a, Object? b, String fallback) {
      for (final v in [a, b]) {
        final text = v?.toString().trim() ?? '';
        if (text.isNotEmpty) return text;
      }
      return fallback;
    }

    return CaseReportData(
      patient: widget.patient,
      visits: widget.visits,
      plans: widget.plans,
      exercises: widget.exercises,
      exerciseLogs: _logs,
      doctorName: pick(
        saved['doctorName'] as String?,
        doctor?.fullName,
        BillReportController.defaultDoctorName,
      ),
      doctorQualifications: pick(
        saved['doctorQual'] as String?,
        doctor?.qualifications,
        BillReportController.defaultDoctorQual,
      ),
      doctorRole: pick(
        saved['doctorRole'] as String?,
        doctor?.title,
        BillReportController.defaultDoctorRole,
      ),
      // Always the clinic's own name; the address and phone come from the
      // doctor's profile first, then the bill settings
      clinicName: 'Shiv Physiotherapy Clinic',
      clinicAddress: pick(
        doctor?.clinicAddress,
        saved['clinicAddr'] as String?,
        BillReportController.defaultClinicAddr,
      ),
      clinicPhone: doctor?.phone?.trim() ?? '',
      includeSessionNotes: _sessionNotes,
      includeExercises: _exercises,
      includePrivateNotes: _privateNotes,
    );
  }

  String get _fileName => CaseReportPdf.fileName(widget.patient);

  Future<void> _share() async {
    try {
      final bytes = await CaseReportPdf.build(_data);
      await Printing.sharePdf(bytes: bytes, filename: _fileName);
    } catch (_) {
      _showError();
    }
  }

  Future<void> _print() async {
    try {
      final data = _data;
      await Printing.layoutPdf(
        name: _fileName,
        onLayout: (format) => CaseReportPdf.build(data, format: format),
      );
    } catch (_) {
      _showError();
    }
  }

  void _showError() => AppSnackBar.error(
    title: 'Could not create the report',
    message: 'Please try again.',
  );

  @override
  Widget build(BuildContext context) {
    final options = [
      ('Session notes', _sessionNotes, () => _sessionNotes = !_sessionNotes),
      ('Exercises', _exercises, () => _exercises = !_exercises),
      ('Private notes', _privateNotes, () => _privateNotes = !_privateNotes),
    ];
    return Scaffold(
      appBar: AppPageHeader(
        title: 'Case report',
        subtitle: widget.patient.fullName,
        actions: [
          AppIconButton(AppIcons.printer, tooltip: 'Print', onTap: _print),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                for (final (i, (label, on, toggle)) in options.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  AppChoiceChip(
                    label: label,
                    selected: on,
                    onTap: () => setState(toggle),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: !_ready
                ? const AppLoading()
                : PdfPreview(
                    // A new key rebuilds the preview when an option changes
                    key: ValueKey('$_sessionNotes$_exercises$_privateNotes'),
                    build: (format) => CaseReportPdf.build(_data),
                    useActions: false,
                    maxPageWidth: 700,
                    scrollViewDecoration: const BoxDecoration(
                      color: AppColors.canvas,
                    ),
                    pdfPreviewPageDecoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: AppCard.shadow,
                    ),
                    loadingWidget: const AppLoading(),
                    onError: (_, _) => AppEmptyState(
                      title: 'Could not create the report',
                      message: 'Go back and try again.',
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: AppButton(
          'Share PDF',
          icon: AppIcons.share,
          onPressed: _ready ? _share : null,
        ),
      ),
    );
  }
}
