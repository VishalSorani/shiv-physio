import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment.dart';
import '/data/models/available_slot.dart';
import '/data/models/user.dart';
import '/data/models/visit_type.dart';
import '/data/modules/appointments_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/user_dashboard/appointment_confirmation/appointment_confirmation_screen.dart';
import '/screens/user_dashboard/book_appointment/review_booking_screen.dart';
import '/utils/formatters.dart';
import '/utils/slot_days.dart';
import '/widgets/app_snackbar.dart';

/// Booking flow: pick visit type, day and time, then review and confirm.
/// Also moves an existing visit when one is passed as the route argument.
class BookAppointmentController extends BaseController {
  static const String visitTypeId = 'visit_type';
  static const String slotsId = 'time_slots';
  static const String reviewId = 'review_booking';

  final AppointmentsRepository _appointmentsRepository;
  final StorageService _storageService;

  BookAppointmentController(this._appointmentsRepository, this._storageService);

  /// The visit being moved, when rescheduling.
  Appointment? _reschedule;
  bool get isReschedule => _reschedule != null;
  Appointment? get originalVisit => _reschedule;

  String get patientName => _storageService.getUser()?.fullName ?? '';

  User? _doctor;
  String get doctorName => formatDoctorName(_doctor?.fullName);
  int? get fee => _doctor?.consultationFee;

  VisitType _visitType = VisitType.followUp;
  VisitType get visitType => _visitType;

  /// What the visit will be called: the old title when rescheduling.
  String get visitTitle => _reschedule?.title ?? _visitType.label;

  // Slots
  SlotDays _days = const SlotDays([]);
  SlotDays get days => _days;
  bool _loadingSlots = true;
  bool get loadingSlots => _loadingSlots;
  bool _failed = false;
  bool get failed => _failed;

  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  DateTime get selectedDate => _selectedDate;

  AvailableSlot? _selectedSlot;
  AvailableSlot? get selectedSlot => _selectedSlot;

  // Review step
  bool _forOther = false;
  bool get forOther => _forOther;
  final TextEditingController otherNameController = TextEditingController();
  final TextEditingController otherPhoneController = TextEditingController();
  final TextEditingController otherAgeController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  bool _isBooking = false;
  bool get isBooking => _isBooking;

  @override
  void onGetArgs(dynamic args) {
    if (args is! Appointment) return;
    _reschedule = args;
    _forOther = args.bookedFor == 'other';
    otherNameController.text = args.otherPersonName ?? '';
    otherPhoneController.text = args.otherPersonPhone ?? '';
    otherAgeController.text = args.otherPersonAge?.toString() ?? '';
    noteController.text = args.patientNote ?? '';
  }

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_book_appointment_screen');
    loadSlots();
    _loadDoctor();
  }

  @override
  void onClose() {
    otherNameController.dispose();
    otherPhoneController.dispose();
    otherAgeController.dispose();
    noteController.dispose();
    super.onClose();
  }

  Future<void> _loadDoctor() async {
    try {
      final info = await _appointmentsRepository.getDoctorInfo();
      _doctor = info == null ? null : User.fromJson(info);
      update([reviewId]);
    } catch (_) {
      // Logged by the repository; the review page shows a generic name
    }
  }

  /// Load every bookable slot. The first time, jump to the first free day.
  Future<void> loadSlots() async {
    final firstLoad = _days.isEmpty;
    _loadingSlots = true;
    _failed = false;
    update([slotsId]);
    try {
      _days = SlotDays(
        await handleAsyncOperation(
          _appointmentsRepository.getAvailableSlots,
          showLoading: false,
        ),
      );
      if (firstLoad) _selectedDate = _days.firstFreeDay ?? _selectedDate;
    } catch (_) {
      _failed = true; // Already reported by handleAsyncOperation
    } finally {
      _selectedSlot = null;
      _loadingSlots = false;
      update([slotsId]);
    }
  }

  void onVisitTypeChanged(VisitType type) {
    _visitType = type;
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

  void onContinue() {
    if (_selectedSlot == null) return;
    Get.to(() => const ReviewBookingScreen());
  }

  void onForOtherChanged(bool value) {
    _forOther = value;
    update([reviewId]);
  }

  Future<void> onConfirm() async {
    final slot = _selectedSlot;
    if (slot == null || _isBooking) return;

    String? textOf(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final otherName = textOf(otherNameController);
    final otherPhone = textOf(otherPhoneController);
    if (_forOther && (otherName == null || otherPhone == null)) {
      AppSnackBar.error(
        title: 'Details missing'.tr,
        message: "Please enter the person's name and phone number.".tr,
      );
      return;
    }

    _isBooking = true;
    update([reviewId]);
    try {
      await handleAsyncOperation(() async {
        // The new time is booked first, so the old visit is never lost if the
        // slot was taken in the meantime.
        final appointment = await _appointmentsRepository.createAppointment(
          startAt: slot.slotStartAt.toUtc(),
          endAt: slot.slotEndAt.toUtc(),
          bookedFor: _forOther ? 'other' : 'self',
          otherPersonName: _forOther ? otherName : null,
          otherPersonPhone: _forOther ? otherPhone : null,
          otherPersonAge: _forOther
              ? int.tryParse(otherAgeController.text.trim())
              : null,
          reason: visitTitle,
          patientNote: textOf(noteController),
        );
        final original = _reschedule;
        if (original != null) {
          await _appointmentsRepository.cancelAppointment(
            appointmentId: original.id,
            // Stored, so always in English
            cancelReason:
                "Moved to "
                "${DateFormat('EEE, d MMM, h:mm a', 'en').format(slot.slotStartAt.toLocal())}",
          );
        }
        trackAnalyticsEvent(
          original == null ? 'appointment_booked' : 'appointment_rescheduled',
        );
        Get.offAllNamed(
          AppointmentConfirmationScreen.appointmentConfirmationScreen,
          arguments: appointment,
        );
      }, showLoading: false);
    } catch (_) {
      // Already reported. The slot may be gone, so refresh the list.
      loadSlots();
    } finally {
      _isBooking = false;
      if (!isClosed) update([reviewId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _days.isEmpty) loadSlots();
  }
}
