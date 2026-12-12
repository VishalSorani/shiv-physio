import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/bill_report.dart';
import '/screens/doctor_dashboard/bill_report/bill_report_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_patient_field.dart';

/// Create a bill for a patient's sessions.
class BillReportScreen extends BaseScreenView<BillReportController> {
  const BillReportScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppPageHeader(
        title: 'Create bill'.tr,
        subtitle: DateFormat('d MMM y').format(DateTime.now()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: const [
          _PatientSection(),
          gap,
          _TreatmentSection(),
          gap,
          _SessionSection(),
          gap,
          _TotalCard(),
          gap,
          _ClinicSection(),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: AppButton(
          'Preview bill'.tr,
          icon: AppIcons.receipt,
          onPressed: controller.generateReport,
        ),
      ),
    );
  }
}

Future<DateTime?> _pickDate(
  BuildContext context, {
  DateTime? initial,
  DateTime? first,
}) => showDatePicker(
  context: context,
  initialDate: initial ?? first ?? DateTime.now(),
  firstDate: first ?? DateTime(2000),
  lastDate: DateTime(2100),
);

class _PatientSection extends StatelessWidget {
  const _PatientSection();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BillReportController>(
      id: BillReportController.formId,
      builder: (c) {
        final date = DateFormat('d MMM y');
        return Column(
          children: [
            AppPatientField(patient: c.selectedPatient, onTap: c.onPatientTap),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSectionTitle('Patient on the bill'.tr),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Name'.tr,
                    controller: c.patientNameController,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 96,
                        child: AppTextField(
                          label: 'Age'.tr,
                          controller: c.patientAgeController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(3),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: AppField(
                          label: 'Gender'.tr,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                AppChoiceChip(
                                  label: 'Male'.tr,
                                  selected: c.patientGender == 'M',
                                  onTap: () => c.setGender('M'),
                                ),
                                AppChoiceChip(
                                  label: 'Female'.tr,
                                  selected: c.patientGender == 'F',
                                  onTap: () => c.setGender('F'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Diagnosis'.tr,
                    controller: c.diagnosisController,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: AppPickerField(
                          label: 'Treated from'.tr,
                          value: c.fromDate == null
                              ? null
                              : date.format(c.fromDate!),
                          hint: 'First session'.tr,
                          icon: AppIcons.calendar,
                          onTap: () async {
                            final picked = await _pickDate(
                              context,
                              initial: c.fromDate,
                            );
                            if (picked != null) c.setFromDate(picked);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppPickerField(
                          label: 'Until'.tr,
                          value: c.toDate == null
                              ? null
                              : date.format(c.toDate!),
                          hint: 'Last session'.tr,
                          icon: AppIcons.calendar,
                          onTap: () async {
                            final picked = await _pickDate(
                              context,
                              initial: c.toDate,
                            );
                            if (picked != null) c.setToDate(picked);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Treated at the patient's home".tr,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      AppSwitch(
                        value: c.isHomeTreatment,
                        onChanged: c.setHomeTreatment,
                        semanticLabel: "Treated at the patient's home".tr,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TreatmentSection extends StatelessWidget {
  const _TreatmentSection();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BillReportController>(
      id: BillReportController.tagsId,
      builder: (c) {
        final suggestions = BillReportController.treatmentHints
            .where((hint) => !c.tags.contains(hint.$2))
            .toList();
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSectionTitle('Treatments'.tr),
              const SizedBox(height: 10),
              if (c.tags.isNotEmpty) ...[
                AppDividedColumn(
                  children: [
                    for (final tag in c.tags)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          AppIconButton(
                            AppIcons.close,
                            tooltip: 'Remove @tag'.trParams({'tag': tag}),
                            iconSize: 18,
                            color: AppColors.muted,
                            onTap: () => c.removeTag(tag),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Add a treatment'.tr,
                      controller: c.tagController,
                      hint: 'Type a name'.tr,
                    ),
                  ),
                  const SizedBox(width: 10),
                  AppButton(
                    'Add'.tr,
                    height: 52,
                    style: AppButtonStyle.tint,
                    onPressed: c.addTagFromInput,
                  ),
                ],
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, value) in suggestions)
                      AppChoiceChip(
                        label: '+ $label',
                        selected: false,
                        onTap: () => c.addTag(value),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SessionSection extends StatelessWidget {
  const _SessionSection();

  static List<String> get _weekdays => [
    'Mon'.tr,
    'Tue'.tr,
    'Wed'.tr,
    'Thu'.tr,
    'Fri'.tr,
    'Sat'.tr,
    'Sun'.tr,
  ];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: GetBuilder<BillReportController>(
        id: BillReportController.datesId,
        builder: (c) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionTitle(
              'Sessions'.tr,
              trailing: c.dates.isEmpty
                  ? null
                  : AppTextLink('Remove all'.tr, onTap: c.clearDates),
            ),
            const SizedBox(height: 10),
            AppSegmentedControl(
              labels: ['One by one'.tr, 'Date range'.tr],
              selectedIndex: c.rangeMode ? 1 : 0,
              onChanged: (index) => c.setRangeMode(index == 1),
            ),
            const SizedBox(height: 12),
            if (c.rangeMode)
              ..._range(context, c)
            else
              AppButton(
                'Add a date'.tr,
                icon: AppIcons.plus,
                height: 48,
                style: AppButtonStyle.tint,
                onPressed: () async {
                  final picked = await _pickDate(context);
                  if (picked != null) c.addDate(picked);
                },
              ),
            if (c.dates.isNotEmpty) ...[
              const SizedBox(height: 10),
              AppDividedColumn(
                children: [
                  for (final date in c.dates)
                    _DateRow(controller: c, date: date),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _range(BuildContext context, BillReportController c) {
    final date = DateFormat('d MMM y');
    return [
      Row(
        children: [
          Expanded(
            child: AppPickerField(
              label: 'From'.tr,
              value: c.rangeFrom == null ? null : date.format(c.rangeFrom!),
              hint: 'Choose'.tr,
              icon: AppIcons.calendar,
              onTap: () async {
                final picked = await _pickDate(context, initial: c.rangeFrom);
                if (picked != null) c.setRangeFrom(picked);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppPickerField(
              label: 'Until'.tr,
              value: c.rangeTo == null ? null : date.format(c.rangeTo!),
              hint: 'Choose'.tr,
              icon: AppIcons.calendar,
              onTap: () async {
                final from = c.rangeFrom;
                final until = c.rangeTo;
                final picked = await _pickDate(
                  context,
                  initial: from != null && until != null && until.isBefore(from)
                      ? from
                      : until,
                  first: from,
                );
                if (picked != null) c.setRangeTo(picked);
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      AppField(
        label: 'Days with a session'.tr,
        child: Wrap(
          spacing: 6,
          runSpacing: 8,
          children: [
            for (final (i, label) in _weekdays.indexed)
              AppChoiceChip(
                label: label,
                selected: !c.excludedWeekdays.contains(i + 1),
                onTap: () => c.toggleExcludedWeekday(i + 1),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      AppButton(
        'Add these dates'.tr,
        icon: AppIcons.plus,
        height: 48,
        style: AppButtonStyle.tint,
        onPressed: c.addDateRange,
      ),
    ];
  }
}

class _DateRow extends StatelessWidget {
  final BillReportController controller;
  final BillSessionDate date;

  const _DateRow({required this.controller, required this.date});

  @override
  Widget build(BuildContext context) {
    final label = DateFormat('EEE, d MMM y').format(date.date);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
        if (date.sessions > 1)
          _step(
            '–',
            'One session less on @label'.trParams({'label': label}),
            -1,
          ),
        Text(
          '${date.sessions}×',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        AppIconButton(
          AppIcons.plus,
          tooltip: 'One session more on @label'.trParams({'label': label}),
          iconSize: 18,
          color: AppColors.primary,
          onTap: () => controller.changeSessions(date, 1),
        ),
        AppIconButton(
          AppIcons.close,
          tooltip: 'Remove @label'.trParams({'label': label}),
          iconSize: 18,
          color: AppColors.muted,
          onTap: () => controller.removeDate(date),
        ),
      ],
    );
  }

  Widget _step(String text, String tooltip, int delta) => AppTappable(
    onTap: () => controller.changeSessions(date, delta),
    semanticLabel: tooltip,
    child: SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    ),
  );
}

class _TotalCard extends StatelessWidget {
  const _TotalCard();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<BillReportController>();
    return AppCard(
      child: Column(
        children: [
          AppTextField(
            label: 'Fee per session'.tr,
            controller: c.priceController,
            prefixText: '₹ ',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: c.onPriceChanged,
          ),
          const SizedBox(height: 12),
          GetBuilder<BillReportController>(
            id: BillReportController.datesId,
            builder: (c) => Column(
              children: [
                AppKeyValueRow('Sessions'.tr, '${c.totalSessions}'),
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
                      formatRupees(c.totalAmount),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Doctor and clinic lines printed on every bill, remembered on this phone.
class _ClinicSection extends StatelessWidget {
  const _ClinicSection();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<BillReportController>();
    const gap = SizedBox(height: 14);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            maintainState: true,
            title: Text(
              'Clinic details on the bill'.tr,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            children: [
              AppTextField(
                label: 'Doctor name'.tr,
                controller: c.doctorNameController,
              ),
              gap,
              AppTextField(
                label: 'Qualifications'.tr,
                controller: c.doctorQualController,
              ),
              gap,
              AppTextField(
                label: 'Designation'.tr,
                controller: c.doctorRoleController,
              ),
              gap,
              AppTextField(
                label: 'Clinic name'.tr,
                controller: c.clinicNameController,
              ),
              gap,
              AppTextField(
                label: 'Clinic address'.tr,
                controller: c.clinicAddrController,
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
