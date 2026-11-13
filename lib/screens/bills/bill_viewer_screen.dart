import 'dart:io';

import 'package:external_path/external_path.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../data/models/bill.dart';
import '../../data/modules/bills_repository.dart';
import '../../widgets/app_snackbar.dart';
import '../doctor_dashboard/bill_report/bill_report_theme.dart';

/// Shows a saved bill PDF with Download / Share / Print (doctor and patient).
class BillViewerScreen extends StatefulWidget {
  final Bill bill;

  const BillViewerScreen({super.key, required this.bill});

  @override
  State<BillViewerScreen> createState() => _BillViewerScreenState();
}

class _BillViewerScreenState extends State<BillViewerScreen> {
  late Future<Uint8List> _pdf;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _pdf = _load();
  }

  Future<Uint8List> _load() =>
      Get.find<BillsRepository>().downloadBillPdf(widget.bill);

  Future<void> _download() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final bytes = await _pdf;
      final savedPath = await saveBillPdfToDevice(bytes, widget.bill.fileName);
      if (savedPath != null) {
        AppSnackBar.success(
          title: 'Downloaded',
          message: 'Saved to Downloads/${savedPath.split('/').last}',
        );
      }
    } catch (_) {
      AppSnackBar.error(title: 'Error', message: 'Could not download the bill');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bill = widget.bill;
    final amount = NumberFormat('#,##,##0', 'en_IN').format(bill.totalAmount);

    return Scaffold(
      backgroundColor: BillReportTheme.bg,
      appBar: AppBar(
        backgroundColor: BillReportTheme.navy,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Physiotherapy Bill',
              style: TextStyle(
                fontFamily: BillReportTheme.serif,
                fontSize: 19,
                color: Colors.white,
              ),
            ),
            Text(
              'Rs. $amount/- · ${bill.totalSessions} sessions',
              style: const TextStyle(
                fontFamily: BillReportTheme.sans,
                fontSize: 12,
                color: BillReportTheme.grd,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Download',
            onPressed: _saving ? null : _download,
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download),
          ),
        ],
      ),
      body: FutureBuilder<Uint8List>(
        future: _pdf,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off,
                      size: 44,
                      color: BillReportTheme.mute,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not load the bill.\nCheck your internet connection.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: BillReportTheme.sans,
                        color: BillReportTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(() => _pdf = _load()),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: BillReportTheme.navy),
            );
          }
          final bytes = snapshot.data!;
          return PdfPreview(
            build: (_) async => bytes,
            pdfFileName: bill.fileName,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            allowPrinting: true,
            allowSharing: true,
            maxPageWidth: 700,
            actionBarTheme: const PdfActionBarTheme(
              backgroundColor: BillReportTheme.navy,
              iconColor: Colors.white,
            ),
          );
        },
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
