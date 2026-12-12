import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/visit_type.dart';
import '/screens/user_dashboard/book_appointment/book_appointment_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_slot_day_picker.dart';

class BookAppointmentScreen extends BaseScreenView<BookAppointmentController> {
  const BookAppointmentScreen({super.key});

  static const String bookAppointmentScreen = '/book-appointment';

  @override
  Widget buildView(BuildContext context) {
    final original = controller.originalVisit;
    return Scaffold(
      appBar: AppPageHeader(
        title: original == null ? 'Book appointment'.tr : 'Reschedule'.tr,
        subtitle: original == null
            ? (controller.patientName.isEmpty
                  ? null
                  : 'Booking for @name'.trParams({
                      'name': controller.patientName,
                    }))
            : 'Now: @day, @time'.trParams({
                'day': formatRelativeDay(original.startAt),
                'time': formatTime(original.startAt),
              }),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          if (original == null) ...[
            AppSectionTitle('Visit type'.tr),
            const SizedBox(height: 10),
            GetBuilder<BookAppointmentController>(
              id: BookAppointmentController.visitTypeId,
              builder: (c) => Column(
                children: [
                  for (final type in VisitType.values) ...[
                    AppRadioRow(
                      title: type.label.tr,
                      subtitle: type.description.tr,
                      selected: c.visitType == type,
                      onTap: () => c.onVisitTypeChanged(type),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          GetBuilder<BookAppointmentController>(
            id: BookAppointmentController.slotsId,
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
        ],
      ),
      bottomNavigationBar: GetBuilder<BookAppointmentController>(
        id: BookAppointmentController.slotsId,
        builder: (c) => AppSlotBottomBar(
          slot: c.selectedSlot,
          buttonLabel: 'Continue'.tr,
          onPressed: c.selectedSlot == null ? null : c.onContinue,
        ),
      ),
    );
  }
}
