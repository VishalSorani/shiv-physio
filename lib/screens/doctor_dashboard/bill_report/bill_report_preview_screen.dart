import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';

import '/data/models/bill.dart';
import '/data/models/bill_report.dart';
import '/data/modules/bills_repository.dart';
import '/utils/bill_report_pdf.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Shows the finished bill. The doctor saves it to the patient's record, where
/// the patient can open it too, and can share or print it.
class BillReportPreviewScreen extends StatefulWidget {
  final BillReportData data;

  /// Patient the bill belongs to; null when the details were typed by hand.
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

  String get _fileName => BillReportPdf.fileName(widget.data);

  Future<void> _share() async {
    try {
      final bytes = await BillReportPdf.build(widget.data);
      await Printing.sharePdf(bytes: bytes, filename: _fileName);
    } catch (_) {
      _showPdfError();
    }
  }

  Future<void> _print() async {
    try {
      await Printing.layoutPdf(
        name: _fileName,
        onLayout: (_) => BillReportPdf.build(widget.data),
      );
    } catch (_) {
      _showPdfError();
    }
  }

  void _showPdfError() => AppSnackBar.error(
    title: 'Could not open the bill'.tr,
    message: 'Please try again.'.tr,
  );

  Future<void> _save({required bool thenShare}) async {
    final patientId = widget.patientId;
    if (patientId == null || _saving) return;
    if (_saved == null) {
      HapticFeedback.mediumImpact();
      setState(() => _saving = true);
      try {
        final bytes = await BillReportPdf.build(widget.data);
        final bill = await Get.find<BillsRepository>().saveBill(
          patientId: patientId,
          data: widget.data,
          pdfBytes: bytes,
          fileName: _fileName,
        );
        _saved = bill;
        AppSnackBar.success(
          title: 'Bill saved'.tr,
          message: 'The patient can now open it in the app.'.tr,
        );
      } catch (e) {
        AppSnackBar.error(
          title: 'Could not save the bill'.tr,
          message: e.toString().replaceFirst('Exception: ', ''),
        );
        return;
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }
    if (thenShare) await _share();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppPageHeader(
          title: 'Bill preview'.tr,
          actions: [
            AppIconButton(AppIcons.printer, tooltip: 'Print'.tr, onTap: _print),
          ],
        ),
        body: PdfPreview(
          build: (_) => BillReportPdf.build(widget.data),
          useActions: false,
          maxPageWidth: 700,
          scrollViewDecoration: const BoxDecoration(color: AppColors.canvas),
          pdfPreviewPageDecoration: BoxDecoration(
            color: Colors.white,
            boxShadow: AppCard.shadow,
          ),
          loadingWidget: const AppLoading(),
          onError: (_, _) => AppEmptyState(
            title: 'Could not create the bill'.tr,
            message: 'Go back, check the details and try again.'.tr,
          ),
        ),
        bottomNavigationBar: AppBottomBar(
          child: widget.patientId == null ? _unlinkedActions() : _actions(),
        ),
      ),
    );
  }

  Widget _actions() => Row(
    children: [
      AppButton(
        _saved == null ? 'Save'.tr : 'Saved'.tr,
        style: AppButtonStyle.outline,
        onPressed: _saved != null || _saving
            ? null
            : () => _save(thenShare: false),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: AppButton(
          _saved == null ? 'Save and share PDF'.tr : 'Share PDF'.tr,
          icon: AppIcons.share,
          isLoading: _saving,
          onPressed: () => _save(thenShare: true),
        ),
      ),
    ],
  );

  Widget _unlinkedActions() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'No patient is chosen, so this bill cannot be saved. '
                'Go back and choose the patient to keep it in their record.'
            .tr,
        style: const TextStyle(fontSize: 12, color: AppColors.muted),
      ),
      const SizedBox(height: 10),
      AppButton('Share PDF'.tr, icon: AppIcons.share, onPressed: _share),
    ],
  );
}
