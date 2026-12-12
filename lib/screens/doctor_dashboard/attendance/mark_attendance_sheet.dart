import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

/// What the doctor filled in to mark a patient.
class AttendanceEntry {
  final TimeOfDay time;
  final bool came;

  /// Shown to the patient with the visit; null when empty.
  final String? note;

  const AttendanceEntry({required this.time, required this.came, this.note});
}

/// Asks came or not, the time and an optional note.
Future<AttendanceEntry?> showMarkAttendanceSheet(
  BuildContext context, {
  required String patientName,
  required DateTime day,
}) => showAppSheet<AttendanceEntry>(
  context,
  title: patientName,
  builder: (_) => _MarkAttendance(day: day),
);

class _MarkAttendance extends StatefulWidget {
  final DateTime day;

  const _MarkAttendance({required this.day});

  @override
  State<_MarkAttendance> createState() => _MarkAttendanceState();
}

class _MarkAttendanceState extends State<_MarkAttendance> {
  late TimeOfDay _time = _defaultTime();
  bool _came = true;
  final TextEditingController _note = TextEditingController();

  /// Now for today, the start of the morning for an earlier day.
  TimeOfDay _defaultTime() {
    final now = DateTime.now();
    if (!DateUtils.isSameDay(widget.day, now)) {
      return const TimeOfDay(hour: 10, minute: 0);
    }
    return TimeOfDay(hour: now.hour, minute: now.minute - now.minute % 5);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showAppTimePicker(context, initial: _time);
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          formatRelativeDay(widget.day),
          style: const TextStyle(fontSize: 14, color: AppColors.body),
        ),
        const SizedBox(height: 14),
        AppSegmentedControl(
          labels: ['Came'.tr, 'Did not come'.tr],
          selectedIndex: _came ? 0 : 1,
          onChanged: (i) => setState(() => _came = i == 0),
        ),
        const SizedBox(height: 16),
        AppPickerField(
          label: 'Time'.tr,
          value: formatTimeOfDay(_time),
          hint: '',
          icon: AppIcons.clock,
          onTap: _pickTime,
        ),
        if (_came) ...[
          const SizedBox(height: 16),
          AppTextField(
            label: 'Session note (optional)'.tr,
            hint: 'For example: ultrasound and knee exercises'.tr,
            helper: 'The patient can read this note.'.tr,
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 3,
          ),
        ],
        const SizedBox(height: 20),
        AppButton(
          'Save attendance'.tr,
          icon: AppIcons.check,
          onPressed: () {
            final note = _note.text.trim();
            Navigator.pop(
              context,
              AttendanceEntry(
                time: _time,
                came: _came,
                note: _came && note.isNotEmpty ? note : null,
              ),
            );
          },
        ),
      ],
    );
  }
}
