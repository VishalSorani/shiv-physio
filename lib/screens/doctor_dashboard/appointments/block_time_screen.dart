import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/modules/availability_repository.dart';
import '/screens/doctor_dashboard/appointments/block_time_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

class BlockTimeBinding extends Bindings {
  final DateTime? day;

  final bool wholeDay;

  BlockTimeBinding({this.day, this.wholeDay = false});

  @override
  void dependencies() {
    Get.put<BlockTimeController>(
      BlockTimeController(
        Get.find<AvailabilityRepository>(),
        day: day,
        wholeDay: wholeDay,
      ),
    );
  }
}

/// Close part of a day, or whole days such as holidays.
class BlockTimeScreen extends BaseScreenView<BlockTimeController> {
  const BlockTimeScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final date = DateFormat('EEE, d MMM y');
    return GetBuilder<BlockTimeController>(
      id: BlockTimeController.formId,
      builder: (c) => Scaffold(
        appBar: AppPageHeader(
          title: 'Block time'.tr,
          subtitle: 'Patients cannot book this time'.tr,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            AppSegmentedControl(
              labels: ['Part of a day'.tr, 'Whole days'.tr],
              selectedIndex: c.wholeDay ? 1 : 0,
              onChanged: c.onModeChanged,
            ),
            const SizedBox(height: 18),
            if (c.wholeDay)
              _pair(
                AppPickerField(
                  label: 'First day'.tr,
                  value: date.format(c.from),
                  hint: '',
                  onTap: c.pickFrom,
                  icon: AppIcons.calendar,
                ),
                AppPickerField(
                  label: 'Last day'.tr,
                  value: date.format(c.to),
                  hint: '',
                  onTap: c.pickTo,
                  icon: AppIcons.calendar,
                ),
              )
            else ...[
              AppPickerField(
                label: 'Day'.tr,
                value: date.format(c.from),
                hint: '',
                onTap: c.pickFrom,
                icon: AppIcons.calendar,
              ),
              const SizedBox(height: 16),
              _pair(
                AppPickerField(
                  label: 'From'.tr,
                  value: formatTimeOfDay(c.startTime),
                  hint: '',
                  onTap: c.pickStartTime,
                  icon: AppIcons.clock,
                ),
                AppPickerField(
                  label: 'Until'.tr,
                  value: formatTimeOfDay(c.endTime),
                  hint: '',
                  onTap: c.pickEndTime,
                  icon: AppIcons.clock,
                ),
              ),
            ],
            const SizedBox(height: 16),
            AppTextField(
              label: 'Reason (optional)'.tr,
              controller: c.reasonController,
              hint: 'For example: tea break'.tr,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            AppNotice(
              icon: const AppIcon(
                AppIcons.calendar,
                size: 20,
                color: AppColors.warning,
              ),
              text:
                  'Visits already booked in this time stay booked. '
                          'Cancel them from the schedule if needed.'
                      .tr,
            ),
          ],
        ),
        bottomNavigationBar: AppBottomBar(
          child: AppButton(
            'Block this time'.tr,
            isLoading: c.isSaving,
            onPressed: c.onSave,
          ),
        ),
      ),
    );
  }

  Widget _pair(Widget first, Widget second) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: first),
      const SizedBox(width: 12),
      Expanded(child: second),
    ],
  );
}
