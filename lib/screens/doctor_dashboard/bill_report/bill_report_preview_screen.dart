import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';

import '../../../data/models/bill.dart';
import '../../../data/models/bill_report.dart';
import '../../../data/modules/bills_repository.dart';
import '../../../utils/bill_report_pdf.dart';
import '../../../widgets/app_snackbar.dart';
import 'bill_report_theme.dart';

/// Shows the generated A4 report with Share / Print actions and lets the
/// doctor save it to the patient's record (visible to the patient too).
class BillReportPreviewScreen extends StatefulWidget {
  final BillReportData data;

  /// Patient the bill belongs to; null when the details were typed manually.
  final String? patientId;

  const BillReportPreviewScreen({
    super.key,
    required this.data,
    this.patientId,
  });

  @override
  State<BillReportPreviewScreen> createState() =>
      _BillReportPreviewScreenState();
}

class _BillReportPreviewScreenState extends State<BillReportPreviewScreen> {
  bool _saving = false;
  Bill? _saved;

  Future<void> _save() async {
    final patientId = widget.patientId;
    if (patientId == null || _saving || _saved != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);
    try {
      final bytes = await BillReportPdf.build(widget.data);
      final bill = await Get.find<BillsRepository>().saveBill(
        patientId: patientId,
        data: widget.data,
        pdfBytes: bytes,
        fileName: BillReportPdf.fileName(widget.data),
      );
      if (!mounted) return;
      setState(() => _saved = bill);
      AppSnackBar.success(
        title: 'Bill saved',
        message: 'The patient can now view and download it in the app',
      );
    } catch (e) {
      AppSnackBar.error(
        title: 'Could not save bill',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final fileName = BillReportPdf.fileName(data);
    final linked = widget.patientId != null;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: BillReportTheme.bg,
        appBar: AppBar(
          backgroundColor: BillReportTheme.navy,
          foregroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          leading: IconButton(
            tooltip: 'Back to form',
            icon: const Icon(Icons.arrow_back),
            onPressed: _saving ? null : () => Get.back(),
          ),
          titleSpacing: 0,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Report Preview',
                style: TextStyle(
                  fontFamily: BillReportTheme.serif,
                  fontSize: 19,
                  color: Colors.white,
                ),
              ),
              Text(
                'Save, share, print or download',
                style: TextStyle(
                  fontFamily: BillReportTheme.sans,
                  fontSize: 12,
                  color: BillReportTheme.grd,
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: PdfPreview(
                build: (format) => BillReportPdf.build(data),
                pdfFileName: fileName,
                canChangePageFormat: false,
                canChangeOrientation: false,
                canDebug: false,
                allowPrinting: true,
                allowSharing: true,
                maxPageWidth: 700,
                pdfPreviewPageDecoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1A1B4F72),
                      blurRadius: 24,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                actionBarTheme: const PdfActionBarTheme(
                  backgroundColor: BillReportTheme.navy,
                  iconColor: Colors.white,
                ),
                loadingWidget: const Center(
                  child: CircularProgressIndicator(color: BillReportTheme.navy),
                ),
                onError: (context, error) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not create the PDF.\n$error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ),
            ),
            _SaveBar(
              linked: linked,
              saving: _saving,
              saved: _saved != null,
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  final bool linked;
  final bool saving;
  final bool saved;
  final VoidCallback onSave;

  const _SaveBar({
    required this.linked,
    required this.saving,
    required this.saved,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    if (!linked) {
      return Container(
        width: double.infinity,
        color: BillReportTheme.lite,
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottom),
        child: const Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: BillReportTheme.mid),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Not linked to a patient. To save this bill to a patient\'s '
                'record, go back and pick the patient using search.',
                style: TextStyle(
                  fontFamily: BillReportTheme.sans,
                  fontSize: 12.5,
                  color: BillReportTheme.navy,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + bottom),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: saving || saved ? null : onSave,
          icon: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(saved ? Icons.check_circle : Icons.save_alt, size: 20),
          label: Text(
            saving
                ? 'Saving…'
                : saved
                ? 'Saved to patient record'
                : 'Save to patient record',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: BillReportTheme.navy,
            foregroundColor: Colors.white,
            disabledBackgroundColor: saved
                ? const Color(0xFF27AE60)
                : BillReportTheme.navy.withValues(alpha: 0.7),
            disabledForegroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontFamily: BillReportTheme.sans,
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
