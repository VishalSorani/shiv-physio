import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/models/appointment_request.dart';
import '/data/models/enums.dart';
import '/utils/contact_actions.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

/// What the doctor can do with a visit.
enum VisitAction { accept, reject, startSession, openRecord, noShow }

/// Shows a visit's details and returns the chosen action.
Future<VisitAction?> showVisitSheet(
  BuildContext context,
  AppointmentRequest request, {
  bool showRecordLink = true,
}) => showAppSheet<VisitAction>(
  context,
  title: request.visitorName,
  builder: (_) => _VisitSheet(request: request, showRecordLink: showRecordLink),
);

/// Asks for an optional reason. Returns null when closed without confirming.
Future<String?> showReasonSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) {
  var reason = '';
  return showAppSheet<String>(
    context,
    title: title,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          style: const TextStyle(fontSize: 14, color: AppColors.body),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Reason (optional)'.tr,
          hint: 'For example: clinic closed that day'.tr,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 2,
          onChanged: (value) => reason = value,
        ),
        const SizedBox(height: 16),
        AppButton(
          confirmLabel,
          style: AppButtonStyle.danger,
          onPressed: () => Navigator.pop(context, reason.trim()),
        ),
      ],
    ),
  );
}

class _VisitSheet extends StatelessWidget {
  final AppointmentRequest request;
  final bool showRecordLink;

  const _VisitSheet({required this.request, required this.showRecordLink});

  @override
  Widget build(BuildContext context) {
    final visit = request.appointment;
    final isOther = visit.bookedFor == 'other';
    final phone =
        (isOther ? visit.otherPersonPhone : request.patient.phone)?.trim() ??
        '';
    final notes = visit.patientNote?.trim() ?? '';
    final isPast = visit.endAt.isBefore(DateTime.now());

    Widget action(
      String label,
      VisitAction value, [
      AppButtonStyle style = AppButtonStyle.primary,
    ]) => AppButton(
      label,
      style: style,
      onPressed: () => Get.back(result: value),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppBadge.appointment(visit.status),
        ),
        const SizedBox(height: 6),
        AppDividedColumn(
          children: [
            AppKeyValueRow('When'.tr, formatVisitTime(visit)),
            AppKeyValueRow('Visit'.tr, visit.title.tr),
            if (isOther)
              AppKeyValueRow(
                'Booked by'.tr,
                request.patient.fullName ?? 'Patient'.tr,
              ),
            if (phone.isNotEmpty) AppKeyValueRow('Phone'.tr, phone),
          ],
        ),
        if (visit.doctorNote?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 8),
          AppDetailRow(
            label: 'Session note'.tr,
            value: visit.doctorNote!.trim(),
          ),
        ],
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 8),
          AppDetailRow(label: 'Note from patient'.tr, value: notes),
        ],
        if (visit.status == AppointmentStatus.cancelled &&
            (visit.cancelReason?.isNotEmpty ?? false)) ...[
          const SizedBox(height: 8),
          AppDetailRow(label: 'Reason'.tr, value: visit.cancelReason!.tr),
        ],
        const SizedBox(height: 18),
        if (visit.status == AppointmentStatus.pending) ...[
          if (!isPast) ...[
            action('Accept'.tr, VisitAction.accept),
            const SizedBox(height: 10),
          ],
          action('Reject'.tr, VisitAction.reject, AppButtonStyle.danger),
          const SizedBox(height: 10),
        ],
        if (visit.status == AppointmentStatus.confirmed) ...[
          if (!DateUtils.dateOnly(
            visit.localStart,
          ).isAfter(DateTime.now())) ...[
            action('Start session'.tr, VisitAction.startSession),
            const SizedBox(height: 10),
          ],
          if (visit.startAt.isBefore(DateTime.now()))
            action(
              'Patient did not come'.tr,
              VisitAction.noShow,
              AppButtonStyle.outline,
            )
          else
            action(
              'Cancel visit'.tr,
              VisitAction.reject,
              AppButtonStyle.danger,
            ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            if (showRecordLink)
              Expanded(
                child: action(
                  'Open record'.tr,
                  VisitAction.openRecord,
                  AppButtonStyle.tint,
                ),
              ),
            if (phone.isNotEmpty) ...[
              if (showRecordLink) const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  'Call'.tr,
                  icon: AppIcons.phone,
                  style: AppButtonStyle.tint,
                  onPressed: () => callPhone(phone),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
