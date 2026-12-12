import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/available_slot.dart';
import '/data/models/user.dart';
import '/data/models/visit_type.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/doctor_dashboard/patients/patients_screen.dart';
import '/utils/formatters.dart';
import '/utils/slot_days.dart';
import '/widgets/app_snackbar.dart';

/// The doctor books a visit for a patient; it is confirmed at once.
class BookVisitController extends BaseController {
  static const String patientId = 'book_visit_patient';
  static const String visitTypeId = 'book_visit_type';
  static const String slotsId = 'book_visit_slots';

  final AppointmentsRepository _appointmentsRepository;

  /// Free time tapped in the schedule, selected once the slots are loaded.
  final DateTime? _wantedStart;

  BookVisitController(
    this._appointmentsRepository, {
    User? patient,
    DateTime? slotStart,
  }) : _patient = patient,
       _wantedStart = slotStart;

  User? _patient;
  User? get patient => _patient;

  VisitType _visitType = VisitType.followUp;
  VisitType get visitType => _visitType;

  final TextEditingController noteController = TextEditingController();

  SlotDays _days = const SlotDays([]);
  SlotDays get days => _days;
  bool _loadingSlots = true;
  bool get loadingSlots => _loadingSlots;
  bool _failed = false;
  bool get failed => _failed;

  late DateTime _selectedDate = DateUtils.dateOnly(
    _wantedStart ?? DateTime.now(),
  );
  DateTime get selectedDate => _selectedDate;

  AvailableSlot? _selectedSlot;
  AvailableSlot? get selectedSlot => _selectedSlot;

  bool _isBooking = false;
  bool get isBooking => _isBooking;
  bool get canBook => _patient != null && _selectedSlot != null && !_isBooking;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_book_visit_screen');
    loadSlots();
  }

  @override
  void onClose() {
    noteController.dispose();
    super.onClose();
  }

  Future<void> loadSlots() async {
    final firstLoad = _days.isEmpty;
    _loadingSlots = true;
    _failed = false;
    _selectedSlot = null;
    update([slotsId]);
    try {
      _days = SlotDays(
        await handleAsyncOperation(
          _appointmentsRepository.getAvailableSlots,
          showLoading: false,
        ),
      );
      if (firstLoad) _preselect();
    } catch (_) {
      _failed = true; // Already reported by handleAsyncOperation
    } finally {
      _loadingSlots = false;
      update([slotsId]);
    }
  }

  void _preselect() {
    final wanted = _wantedStart;
    if (wanted == null) {
      _selectedDate = _days.firstFreeDay ?? _selectedDate;
      return;
    }
    for (final slot in _days.on(_selectedDate)) {
      if (slot.slotStartAt.isAtSameMomentAs(wanted)) _selectedSlot = slot;
    }
  }

  Future<void> onPatientTap() async {
    final picked = await PatientPickerScreen.open();
    if (picked == null) return;
    _patient = picked;
    update([patientId, slotsId]);
  }

  void onVisitTypeChanged(int index) {
    _visitType = VisitType.values[index];
    update([visitTypeId]);
  }

  void onDateSelected(DateTime date) {
    _selectedDate = DateUtils.dateOnly(date);
    _selectedSlot = null;
    update([slotsId]);
  }

  void onSlotSelected(AvailableSlot slot) {
    _selectedSlot = slot;
    update([slotsId]);
  }

  Future<void> onBook() async {
    final patient = _patient;
    final slot = _selectedSlot;
    if (patient == null || slot == null || _isBooking) return;
    _isBooking = true;
    update([slotsId]);
    try {
      final note = noteController.text.trim();
      await handleAsyncOperation(
        () => _appointmentsRepository.bookForPatient(
          patient: patient,
          slot: slot,
          visitType: _visitType.label,
          note: note.isEmpty ? null : note,
        ),
        showLoading: false,
      );
      trackAnalyticsEvent('visit_booked_by_doctor');
      Get.back(result: true);
      AppSnackBar.success(
        title: 'Visit booked'.tr,
        message: '@name, @day at @time'.trParams({
          'name': patient.fullName ?? 'Patient',
          'day': formatRelativeDay(slot.slotStartAt),
          'time': formatTime(slot.slotStartAt),
        }),
      );
    } catch (_) {
      // Already reported; the time may have been taken, so load fresh slots
      _isBooking = false;
      await loadSlots();
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) loadSlots();
  }
}
