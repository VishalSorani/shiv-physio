import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/user.dart';
import '/data/models/visit_type.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/doctor_dashboard/appointments/book_visit_controller.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_patient_field.dart';
import '/widgets/app_slot_day_picker.dart';

class BookVisitBinding extends Bindings {
  final User? patient;
  final DateTime? slotStart;

  BookVisitBinding({this.patient, this.slotStart});

  @override
  void dependencies() {
    Get.put<BookVisitController>(
      BookVisitController(
        Get.find<AppointmentsRepository>(),
        patient: patient,
        slotStart: slotStart,
      ),
    );
  }
}

/// New appointment: patient, visit type, time and an optional note.
class BookVisitScreen extends BaseScreenView<BookVisitController> {
  const BookVisitScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'New appointment'.tr),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          GetBuilder<BookVisitController>(
            id: BookVisitController.patientId,
            builder: (c) =>
                AppPatientField(patient: c.patient, onTap: c.onPatientTap),
          ),
          const SizedBox(height: 16),
          AppField(
            label: 'Visit'.tr,
            child: GetBuilder<BookVisitController>(
              id: BookVisitController.visitTypeId,
              builder: (c) => AppSegmentedControl(
                labels: [for (final type in VisitType.values) type.label.tr],
                selectedIndex: c.visitType.index,
                onChanged: c.onVisitTypeChanged,
              ),
            ),
          ),
          const SizedBox(height: 18),
          GetBuilder<BookVisitController>(
            id: BookVisitController.slotsId,
            builder: (c) => AppSlotDayPicker(
              days: c.days,
              loading: c.loadingSlots,
              failed: c.failed,
              selectedDate: c.selectedDate,
              selectedSlot: c.selectedSlot,
              onDateSelected: c.onDateSelected,
              onSlotSelected: c.onSlotSelected,
              onRetry: c.loadSlots,
            ),
          ),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Note (optional)'.tr,
            controller: controller.noteController,
            hint: 'For example: bring the MRI report'.tr,
            helper: 'The patient can see this note.'.tr,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
          ),
        ],
      ),
      bottomNavigationBar: GetBuilder<BookVisitController>(
        id: BookVisitController.slotsId,
        builder: (c) => AppSlotBottomBar(
          slot: c.selectedSlot,
          buttonLabel: 'Book visit'.tr,
          isLoading: c.isBooking,
          onPressed: c.canBook ? c.onBook : null,
        ),
      ),
    );
  }
}
