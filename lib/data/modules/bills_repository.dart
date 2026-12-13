import '/core/localization/notification_text.dart';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../base_class/base_repository.dart';
import '../models/bill.dart';
import '../models/bill_report.dart';
import '../service/storage_service.dart';
import 'notification_repository.dart';

/// Saved physiotherapy bills: PDF in Firebase Storage, details in Supabase.
class BillsRepository extends BaseRepository {
  final SupabaseClient _supabase;
  final StorageService _storageService;
  final NotificationRepository _notificationRepository;
  final Dio _dio;

  BillsRepository({
    required SupabaseClient supabase,
    required StorageService storageService,
    required NotificationRepository notificationRepository,
    Dio? dio,
  }) : _supabase = supabase,
       _storageService = storageService,
       _notificationRepository = notificationRepository,
       _dio = dio ?? Dio();

  String? get _currentUserId => _storageService.getUser()?.id;

  /// Bills belong to the clinic's main doctor, whichever doctor wrote them,
  /// so every doctor account sees the same totals.
  String? get _clinicDoctorId => _storageService.getClinicDoctorId();

  /// Upload the PDF and store the bill for [patientId]. Notifies the patient.
  Future<Bill> saveBill({
    required String patientId,
    required BillReportData data,
    required Uint8List pdfBytes,
    required String fileName,
  }) async {
    String? storagePath;
    try {
      final doctorId = _clinicDoctorId;
      if (doctorId == null) throw Exception('Please sign in again');

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      storagePath = 'bills/$patientId/${timestamp}_$fileName';
      logD('Uploading bill PDF: $storagePath');

      final ref = FirebaseStorage.instance.ref().child(storagePath);
      final snapshot = await ref.putData(
        pdfBytes,
        SettableMetadata(contentType: 'application/pdf'),
      );
      final pdfUrl = await snapshot.ref.getDownloadURL();

      final row = await _supabase
          .from('bills')
          .insert({
            'patient_id': patientId,
            'doctor_id': doctorId,
            'patient_name': data.patientName.trim().isEmpty
                ? 'Patient'
                : data.patientName.trim(),
            'from_date': data.fromDate?.toIso8601String().substring(0, 10),
            'to_date': data.toDate?.toIso8601String().substring(0, 10),
            'total_sessions': data.totalSessions,
            'price_per_session': data.pricePerSession,
            'total_amount': data.totalFees,
            'is_home_treatment': data.isHomeTreatment,
            'report_data': data.toJson(),
            'pdf_url': pdfUrl,
            'storage_path': storagePath,
            'file_name': fileName,
          })
          .select()
          .single();

      final bill = Bill.fromJson(row);
      logI('Bill saved: ${bill.id}');

      // ignore: discarded_futures
      _notifyPatient(bill);
      return bill;
    } catch (e) {
      logE('Error saving bill', error: e);
      if (storagePath != null) await _deleteFile(storagePath);
      handleRepositoryError(e);
    }
  }

  Future<void> _notifyPatient(Bill bill) async {
    try {
      await _notificationRepository.sendNotificationToUser(
        userId: bill.patientId,
        title: NotificationText.outgoing('New bill available'),
        message: NotificationText.outgoing(NotificationText.bill, {
          'amount': '${bill.totalAmount}',
        }),
        notificationType: 'bill_created',
        relatedId: bill.id,
        data: {'type': 'bill_created', 'bill_id': bill.id},
      );
    } catch (e) {
      logW('Could not notify patient about bill: $e');
    }
  }

  /// Bills of one patient, newest first.
  Future<List<Bill>> getPatientBills(String patientId) async {
    try {
      final rows = await _supabase
          .from('bills')
          .select()
          .eq('patient_id', patientId)
          .order('created_at', ascending: false);
      return (rows as List)
          .map((r) => Bill.fromJson(Map<String, dynamic>.from(r)))
          .toList();
    } catch (e) {
      logE('Error fetching bills', error: e);
      handleRepositoryError(e);
    }
  }

  /// Bills of the signed-in patient.
  Future<List<Bill>> getMyBills() async {
    final userId = _currentUserId;
    if (userId == null) return [];
    return getPatientBills(userId);
  }

  /// Total amount billed by the clinic in [from, to).
  Future<int> getBilledTotal({
    required DateTime from,
    required DateTime to,
  }) async => (await getBillsSummary(from: from, to: to)).total;

  /// Number of bills and their total amount in [from, to).
  Future<({int count, int total})> getBillsSummary({
    required DateTime from,
    required DateTime to,
  }) async {
    final doctorId = _clinicDoctorId;
    if (doctorId == null) return (count: 0, total: 0);
    try {
      final rows = await _supabase
          .from('bills')
          .select('total_amount')
          .eq('doctor_id', doctorId)
          .gte('created_at', from.toUtc().toIso8601String())
          .lt('created_at', to.toUtc().toIso8601String());
      final total = rows.fold<int>(
        0,
        (sum, r) => sum + ((r['total_amount'] as num?)?.toInt() ?? 0),
      );
      return (count: rows.length, total: total);
    } catch (e) {
      logE('Error fetching bills summary', error: e);
      handleRepositoryError(e);
    }
  }

  Future<void> deleteBill(Bill bill) async {
    try {
      await _supabase.from('bills').delete().eq('id', bill.id);
      if (bill.storagePath != null) await _deleteFile(bill.storagePath!);
      logI('Bill deleted: ${bill.id}');
    } catch (e) {
      logE('Error deleting bill', error: e);
      handleRepositoryError(e);
    }
  }

  /// Download the stored PDF.
  Future<Uint8List> downloadBillPdf(Bill bill) async {
    try {
      final response = await _dio.get<List<int>>(
        bill.pdfUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) throw Exception('Empty file');
      return Uint8List.fromList(data);
    } catch (e) {
      logE('Error downloading bill PDF', error: e);
      handleRepositoryError(
        Exception(
          'Could not download the bill. Check your internet connection.',
        ),
      );
    }
  }

  /// Storage paths of all bills of a patient (used when deleting a patient).
  Future<List<String>> getBillStoragePaths(String patientId) async {
    try {
      final rows = await _supabase
          .from('bills')
          .select('storage_path')
          .eq('patient_id', patientId);
      return (rows as List)
          .map((r) => r['storage_path']?.toString())
          .whereType<String>()
          .where((p) => p.isNotEmpty)
          .toList();
    } catch (e) {
      logW('Could not read bill files for patient $patientId: $e');
      return [];
    }
  }

  Future<void> deleteBillFiles(List<String> storagePaths) async {
    for (final path in storagePaths) {
      await _deleteFile(path);
    }
  }

  Future<void> _deleteFile(String storagePath) async {
    try {
      await FirebaseStorage.instance.ref().child(storagePath).delete();
    } catch (e) {
      logW('Could not delete bill file $storagePath: $e');
    }
  }
}
