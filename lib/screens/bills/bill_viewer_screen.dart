import 'dart:io';

import 'package:external_path/external_path.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '/data/models/bill.dart';
import '/data/modules/bills_repository.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// One bill: summary, share, download and the PDF itself (doctor + patient).
class BillViewerScreen extends StatefulWidget {
  final Bill bill;

  const BillViewerScreen({super.key, required this.bill});

  @override
  State<BillViewerScreen> createState() => _BillViewerScreenState();
}

class _BillViewerScreenState extends State<BillViewerScreen> {
  Future<Uint8List>? _pdf;
  _BillAction? _busy;

  Bill get _bill => widget.bill;

  /// The PDF is downloaded once, the first time it is needed.
  Future<Uint8List> _load() async {
    final pending = _pdf ??= Get.find<BillsRepository>().downloadBillPdf(_bill);
    try {
      return await pending;
    } catch (_) {
      _pdf = null;
      rethrow;
    }
  }

  Future<void> _run(_BillAction action) async {
    if (_busy != null) return;
    setState(() => _busy = action);
    try {
      final bytes = await _load();
      switch (action) {
        case _BillAction.view:
          Get.to(() => _BillPdfScreen(bytes: bytes, fileName: _bill.fileName));
        case _BillAction.share:
          await Printing.sharePdf(bytes: bytes, filename: _bill.fileName);
        case _BillAction.download:
          final path = await saveBillPdfToDevice(bytes, _bill.fileName);
          if (path != null) {
            AppSnackBar.success(
              title: 'Downloaded'.tr,
              message: 'Saved to Downloads/@last'.trParams({
                'last': path.split('/').last,
              }),
            );
          }
      }
    } catch (_) {
      AppSnackBar.error(
        title: 'Could not load the bill'.tr,
        message: 'Check your internet connection and try again.'.tr,
      );
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Bill'.tr),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          _Details(bill: _bill),
          const SizedBox(height: 14),
          _Amounts(bill: _bill),
          const SizedBox(height: 14),
          AppButton(
            'View full bill'.tr,
            style: AppButtonStyle.tint,
            icon: AppIcons.document,
            isLoading: _busy == _BillAction.view,
            onPressed: () => _run(_BillAction.view),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: Row(
          children: [
            Expanded(
              child: AppButton(
                'Share'.tr,
                style: AppButtonStyle.outline,
                icon: AppIcons.share,
                isLoading: _busy == _BillAction.share,
                onPressed: () => _run(_BillAction.share),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                'Download'.tr,
                icon: AppIcons.download,
                isLoading: _busy == _BillAction.download,
                onPressed: () => _run(_BillAction.download),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _BillAction { view, share, download }

class _Details extends StatelessWidget {
  final Bill bill;

  const _Details({required this.bill});

  @override
  Widget build(BuildContext context) {
    final report = bill.reportData;
    final clinic = report?.clinicName.trim() ?? '';
    final address = report?.clinicAddr.trim() ?? '';
    final cells = [
      ('Billed to'.tr, bill.patientName),
      ('Date'.tr, DateFormat('d MMM y').format(bill.createdAt.toLocal())),
      if (bill.periodLabel.isNotEmpty) ('Treatment'.tr, bill.periodLabel),
      if (report != null && report.doctorName.isNotEmpty)
        ('Doctor'.tr, formatDoctorName(report.doctorName)),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            clinic.isEmpty ? 'Shiv Physiotherapy Clinic'.tr : clinic,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              address,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (label, value) in cells)
                  SizedBox(
                    width: (constraints.maxWidth - 10) / 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                        Text(
                          value,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Amounts extends StatelessWidget {
  final Bill bill;

  const _Amounts({required this.bill});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          AppKeyValueRow(
            'Treatment at'.tr,
            bill.isHomeTreatment ? 'At home'.tr : 'Clinic'.tr,
          ),
          AppKeyValueRow('Sessions'.tr, '${bill.totalSessions}'),
          AppKeyValueRow(
            'Price per session'.tr,
            formatRupees(bill.pricePerSession),
          ),
          const Divider(height: 20, color: AppColors.border),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total'.tr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                formatRupees(bill.totalAmount),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BillPdfScreen extends StatelessWidget {
  final Uint8List bytes;
  final String fileName;

  const _BillPdfScreen({required this.bytes, required this.fileName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Full bill'.tr),
      body: PdfPreview(
        build: (_) async => bytes,
        pdfFileName: fileName,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        maxPageWidth: 700,
        actionBarTheme: const PdfActionBarTheme(
          backgroundColor: AppColors.primary,
          iconColor: Colors.white,
        ),
      ),
    );
  }
}

/// Saves the PDF to the phone. Android: public Downloads folder; otherwise (or
/// if that fails) opens the share sheet so the user can "Save to Files".
/// Returns the saved path on Android, or null when the share sheet was used.
Future<String?> saveBillPdfToDevice(Uint8List bytes, String fileName) async {
  if (Platform.isAndroid) {
    try {
      final dir = await ExternalPath.getExternalStoragePublicDirectory(
        ExternalPath.DIRECTORY_DOWNLOAD,
      );
      var file = File('$dir/$fileName');
      var i = 1;
      final base = fileName.replaceAll(RegExp(r'\.pdf$'), '');
      while (await file.exists()) {
        file = File('$dir/$base ($i).pdf');
        i++;
      }
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      // Older Android versions need storage permission; use the share sheet.
    }
  }
  await Printing.sharePdf(bytes: bytes, filename: fileName);
  return null;
}
