import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../data/base_class/base_screen.dart';
import '../../../data/models/bill_report.dart';
import '../../../utils/bill_report_pdf.dart';
import 'bill_report_controller.dart';
import 'bill_report_theme.dart';

/// Physio bill / report generator (clone of physio_report_generator.html).
class BillReportScreen extends BaseScreenView<BillReportController> {
  const BillReportScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final base = Theme.of(context);
    final theme = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: BillReportTheme.navy,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: BillReportTheme.ink,
      ),
      textTheme: base.textTheme.apply(fontFamily: BillReportTheme.sans),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: BillReportTheme.mid,
      ),
    );

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _TopBar(onBack: () => Get.back()),
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: const [
              _DoctorInfoSection(),
              _PatientInfoSection(),
              _TreatmentSection(),
              _SessionsSection(),
            ],
          ),
        ),
        bottomNavigationBar: const _GenerateBar(),
      ),
    );
  }
}

// ── TOP BAR ───────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: BillReportTheme.navy,
      foregroundColor: Colors.white,
      toolbarHeight: 66,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      elevation: 4,
      shadowColor: BillReportTheme.navy.withValues(alpha: 0.3),
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back),
        onPressed: onBack,
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: BillReportTheme.mid,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.local_hospital,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Physio Report Generator',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: BillReportTheme.serif,
                    fontSize: 20,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  'Shiv Physiotherapy Clinic · Rajkot',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: BillReportTheme.sans,
                    fontSize: 12.5,
                    color: BillReportTheme.grd,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── SECTIONS ──────────────────────────────────────────────────────────────

class _DoctorInfoSection extends StatefulWidget {
  const _DoctorInfoSection();

  @override
  State<_DoctorInfoSection> createState() => _DoctorInfoSectionState();
}

class _DoctorInfoSectionState extends State<_DoctorInfoSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<BillReportController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(
          'Doctor Info',
          trailing: _SmallButton(
            label: _expanded ? 'Done' : 'Edit',
            onTap: () => setState(() => _expanded = !_expanded),
          ),
        ),
        if (!_expanded)
          GestureDetector(
            onTap: () => setState(() => _expanded = true),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BillReportTheme.lite,
                border: Border.all(color: BillReportTheme.grd, width: 1.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  c.doctorNameController,
                  c.doctorQualController,
                  c.clinicNameController,
                ]),
                builder: (_, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.doctorNameController.text,
                      style: const TextStyle(
                        fontFamily: BillReportTheme.serif,
                        fontSize: 17,
                        color: BillReportTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '(${c.doctorQualController.text}) · ${c.clinicNameController.text}',
                      style: const TextStyle(
                        fontFamily: BillReportTheme.sans,
                        fontSize: 12.5,
                        color: BillReportTheme.mute,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          _Field(label: 'Doctor Name', controller: c.doctorNameController),
          _Field(label: 'Qualifications', controller: c.doctorQualController),
          _Field(label: 'Designation', controller: c.doctorRoleController),
          _Field(label: 'Clinic Name', controller: c.clinicNameController),
          _Field(
            label: 'Clinic Address',
            controller: c.clinicAddrController,
            maxLines: 3,
          ),
        ],
      ],
    );
  }
}

class _PatientInfoSection extends StatelessWidget {
  const _PatientInfoSection();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BillReportController>(
      id: BillReportController.formId,
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('Patient Info'),
          const _PatientSearch(),
          const SizedBox(height: 14),
          _ToggleRow(
            title: 'Home Treatment',
            subtitle: "Treatment given at patient's residence",
            value: c.isHomeTreatment,
            onChanged: c.setHomeTreatment,
          ),
          _Field(
            label: 'Patient Name',
            controller: c.patientNameController,
            hint: 'e.g. MR. ARVIND BHAI JETHVA',
            capitalization: TextCapitalization.characters,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Field(
                  label: 'Age',
                  controller: c.patientAgeController,
                  hint: 'e.g. 65',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LabeledBox(
                  label: 'Gender',
                  child: DropdownButtonFormField<String>(
                    initialValue: c.patientGender,
                    isExpanded: true,
                    style: BillReportTheme.input,
                    decoration: BillReportTheme.inputDecoration(),
                    dropdownColor: Colors.white,
                    items: const [
                      DropdownMenuItem(value: 'M', child: Text('Male (M)')),
                      DropdownMenuItem(value: 'F', child: Text('Female (F)')),
                    ],
                    onChanged: (v) {
                      if (v != null) c.setGender(v);
                    },
                  ),
                ),
              ),
            ],
          ),
          _Field(
            label: 'Diagnosis',
            controller: c.diagnosisController,
            hint: 'e.g. LT TKR Post Operative',
          ),
          Row(
            children: [
              Expanded(
                child: _DateField(
                  label: 'From Date',
                  value: c.fromDate,
                  onChanged: c.setFromDate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateField(
                  label: 'To Date',
                  value: c.toDate,
                  firstDate: c.fromDate,
                  onChanged: c.setToDate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PatientSearch extends StatelessWidget {
  const _PatientSearch();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BillReportController>(
      id: BillReportController.searchId,
      builder: (c) {
        if (c.selectedPatient != null) {
          final p = c.selectedPatient!;
          return Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            decoration: BoxDecoration(
              color: BillReportTheme.lite,
              border: Border.all(color: BillReportTheme.mid, width: 1.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.person, color: BillReportTheme.navy, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Filled from patient record',
                        style: TextStyle(
                          fontFamily: BillReportTheme.sans,
                          fontSize: 11,
                          color: BillReportTheme.mute,
                        ),
                      ),
                      Text(
                        p.fullName ?? 'Patient',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: BillReportTheme.sans,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: BillReportTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: c.clearSelectedPatient,
                  child: const Text(
                    'Change',
                    style: TextStyle(
                      fontFamily: BillReportTheme.sans,
                      color: BillReportTheme.mid,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Search existing patient (or fill manually below)',
              style: BillReportTheme.label,
            ),
            const SizedBox(height: 5),
            TextField(
              controller: c.searchController,
              style: BillReportTheme.input,
              textInputAction: TextInputAction.search,
              onChanged: c.onSearchChanged,
              decoration: BillReportTheme.inputDecoration(
                hint: 'Search by name or phone…',
                suffixIcon: c.isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: BillReportTheme.mid,
                          ),
                        ),
                      )
                    : const Icon(Icons.search, color: BillReportTheme.mid),
              ),
            ),
            if (c.searchResults.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: BillReportTheme.grd, width: 1.5),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: BillReportTheme.navy.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < c.searchResults.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: BillReportTheme.lite),
                      _PatientResultTile(
                        name: c.searchResults[i].fullName ?? 'Unnamed patient',
                        subtitle: [
                          if (c.searchResults[i].age != null)
                            '${c.searchResults[i].age} yrs',
                          if ((c.searchResults[i].gender ?? '').isNotEmpty)
                            c.searchResults[i].gender!,
                          if ((c.searchResults[i].phone ?? '').isNotEmpty)
                            c.searchResults[i].phone!,
                        ].join(' · '),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          c.selectPatient(c.searchResults[i]);
                        },
                      ),
                    ],
                  ],
                ),
              )
            else if (!c.isSearching &&
                c.searchController.text.trim().isNotEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 2),
                child: Text(
                  'No patient found — fill the details manually.',
                  style: TextStyle(
                    fontFamily: BillReportTheme.sans,
                    fontSize: 12.5,
                    color: BillReportTheme.mute,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PatientResultTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final VoidCallback onTap;

  const _PatientResultTile({
    required this.name,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: BillReportTheme.lite,
              child: Text(
                initials.isEmpty ? '?' : initials,
                style: const TextStyle(
                  fontFamily: BillReportTheme.sans,
                  fontWeight: FontWeight.w600,
                  color: BillReportTheme.navy,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: BillReportTheme.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: BillReportTheme.ink,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: BillReportTheme.sans,
                        fontSize: 12,
                        color: BillReportTheme.mute,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.north_west, size: 16, color: BillReportTheme.mid),
          ],
        ),
      ),
    );
  }
}

class _TreatmentSection extends StatelessWidget {
  const _TreatmentSection();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BillReportController>(
      id: BillReportController.tagsId,
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('Treatment Protocol'),
          const Text(
            'Treatments (type & tap Add, or tap suggestions)',
            style: BillReportTheme.label,
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: BillReportTheme.lite,
                    border: Border.all(color: BillReportTheme.grd, width: 1.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final t in c.tags)
                        _TagChip(label: t, onRemove: () => c.removeTag(t)),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 120),
                        child: IntrinsicWidth(
                          child: TextField(
                            controller: c.tagController,
                            style: BillReportTheme.input.copyWith(fontSize: 14),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => c.addTagFromInput(),
                            onChanged: (v) {
                              if (v.endsWith(',')) {
                                c.tagController.text = v.substring(
                                  0,
                                  v.length - 1,
                                );
                                c.addTagFromInput();
                              }
                            },
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              hintText: 'Add treatment...',
                              hintStyle: BillReportTheme.input.copyWith(
                                fontSize: 14,
                                color: BillReportTheme.mute.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    c.addTagFromInput();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BillReportTheme.navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: BillReportTheme.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('+ Add'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (final (label, value) in BillReportController.treatmentHints)
                _HintChip(
                  label: label,
                  selected: c.tags.contains(value),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    c.addTag(value);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionsSection extends StatelessWidget {
  const _SessionsSection();

  static const _weekdays = [
    (DateTime.sunday, 'Sun'),
    (DateTime.monday, 'Mon'),
    (DateTime.tuesday, 'Tue'),
    (DateTime.wednesday, 'Wed'),
    (DateTime.thursday, 'Thu'),
    (DateTime.friday, 'Fri'),
    (DateTime.saturday, 'Sat'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = Get.find<BillReportController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Sessions & Fees'),
        _Field(
          label: 'Fee Per Session (Rs.)',
          controller: c.priceController,
          keyboardType: TextInputType.number,
        ),
        const Text('Session Dates', style: BillReportTheme.label),
        const SizedBox(height: 5),
        GetBuilder<BillReportController>(
          id: BillReportController.datesId,
          builder: (c) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _DateTab(
                      icon: Icons.event,
                      label: 'Single Dates',
                      active: !c.rangeMode,
                      onTap: () => c.setRangeMode(false),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DateTab(
                      icon: Icons.date_range,
                      label: 'Date Range',
                      active: c.rangeMode,
                      onTap: () => c.setRangeMode(true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!c.rangeMode)
                _SmallButton(
                  label: '+ Add Date',
                  icon: Icons.calendar_today,
                  expand: true,
                  onTap: () async {
                    final picked = await _pickDate(
                      context,
                      initial: DateTime.now(),
                    );
                    if (picked != null) c.addDate(picked);
                  },
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _DateField(
                        label: 'From',
                        value: c.rangeFrom,
                        onChanged: c.setRangeFrom,
                        bottomSpacing: 0,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DateField(
                        label: 'To',
                        value: c.rangeTo,
                        firstDate: c.rangeFrom,
                        onChanged: c.setRangeTo,
                        bottomSpacing: 0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Exclude days of week',
                  style: BillReportTheme.label,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final (day, label) in _weekdays)
                      _DayToggle(
                        label: label,
                        excluded: c.excludedWeekdays.contains(day),
                        onTap: () => c.toggleExcludedWeekday(day),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _SmallButton(
                  label: '+ Add Range',
                  expand: true,
                  onTap: c.addDateRange,
                ),
              ],
              const SizedBox(height: 8),
              _DateGrid(dates: c.dates, controller: c),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    c.dates.isEmpty
                        ? ''
                        : '${c.dates.length} day${c.dates.length > 1 ? 's' : ''} · '
                              '${c.totalSessions} session${c.totalSessions > 1 ? 's' : ''}',
                    style: const TextStyle(
                      fontFamily: BillReportTheme.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: BillReportTheme.mid,
                    ),
                  ),
                  _DangerButton(
                    label: 'Clear All',
                    onTap: c.dates.isEmpty
                        ? null
                        : () => _confirmClear(context, c),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    BillReportController c,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all dates?'),
        content: Text('Remove all ${c.dates.length} session dates?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Clear',
              style: TextStyle(color: BillReportTheme.danger),
            ),
          ),
        ],
      ),
    );
    if (ok == true) c.clearDates();
  }
}

class _DateGrid extends StatelessWidget {
  final List<BillSessionDate> dates;
  final BillReportController controller;

  const _DateGrid({required this.dates, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BillReportTheme.lite,
        border: Border.all(color: BillReportTheme.grd, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: dates.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(4),
              child: Text(
                'No dates added yet.',
                style: TextStyle(
                  fontFamily: BillReportTheme.sans,
                  fontSize: 13,
                  color: Color(0xFF999999),
                ),
              ),
            )
          : GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.45,
              children: [
                for (final d in dates)
                  _DateItem(
                    date: d,
                    onRemove: () => controller.removeDate(d),
                    onMinus: () => controller.changeSessions(d, -1),
                    onPlus: () => controller.changeSessions(d, 1),
                  ),
              ],
            ),
    );
  }
}

class _DateItem extends StatelessWidget {
  final BillSessionDate date;
  final VoidCallback onRemove;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  const _DateItem({
    required this.date,
    required this.onRemove,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BillReportTheme.grd, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      BillReportPdf.formatDateShort(date.date),
                      style: const TextStyle(
                        fontFamily: BillReportTheme.sans,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: BillReportTheme.navy,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: IconButton(
                      tooltip: 'Remove date',
                      padding: EdgeInsets.zero,
                      onPressed: onRemove,
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: BillReportTheme.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            height: 30,
            decoration: const BoxDecoration(
              color: BillReportTheme.lite,
              border: Border(top: BorderSide(color: BillReportTheme.grd)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SessButton(
                  icon: Icons.remove,
                  tooltip: 'Remove session',
                  onTap: onMinus,
                ),
                SizedBox(
                  width: 24,
                  child: Text(
                    '${date.sessions}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: BillReportTheme.sans,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: BillReportTheme.navy,
                    ),
                  ),
                ),
                _SessButton(
                  icon: Icons.add,
                  tooltip: 'Add session',
                  onTap: onPlus,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _SessButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: BillReportTheme.grd, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: 14, color: BillReportTheme.navy),
        ),
      ),
    );
  }
}

// ── GENERATE BAR ──────────────────────────────────────────────────────────

class _GenerateBar extends StatelessWidget {
  const _GenerateBar();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<BillReportController>();
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: BillReportTheme.grd, width: 1.5)),
      ),
      child: AnimatedBuilder(
        animation: c.priceController,
        builder: (_, _) => GetBuilder<BillReportController>(
          id: BillReportController.datesId,
          builder: (c) {
            final price =
                int.tryParse(c.priceController.text.trim()) ??
                BillReportController.defaultPrice;
            final total = c.totalSessions * price;
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Rs. ${NumberFormat('#,##,##0', 'en_IN').format(total)}/-',
                        style: const TextStyle(
                          fontFamily: BillReportTheme.sans,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: BillReportTheme.navy,
                        ),
                      ),
                      Text(
                        '${c.totalSessions} session${c.totalSessions == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontFamily: BillReportTheme.sans,
                          fontSize: 12,
                          color: BillReportTheme.mute,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      FocusScope.of(context).unfocus();
                      c.generateReport();
                    },
                    icon: const Icon(Icons.bolt, size: 20),
                    label: const Text('Generate Report'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BillReportTheme.navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: BillReportTheme.sans,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── SMALL WIDGETS ─────────────────────────────────────────────────────────

Future<DateTime?> _pickDate(
  BuildContext context, {
  DateTime? initial,
  DateTime? firstDate,
}) {
  final now = DateTime.now();
  final first = firstDate ?? DateTime(now.year - 5);
  var init = initial ?? now;
  if (init.isBefore(first)) init = first;
  return showDatePicker(
    context: context,
    initialDate: init,
    firstDate: first,
    lastDate: DateTime(now.year + 2, 12, 31),
    builder: (ctx, child) => Theme(
      data: Theme.of(ctx).copyWith(
        colorScheme: Theme.of(ctx).colorScheme.copyWith(
          primary: BillReportTheme.navy,
          onPrimary: Colors.white,
        ),
      ),
      child: child!,
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const _SectionTitle(this.text, {this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Text(text.toUpperCase(), style: BillReportTheme.sectionTitle),
          const SizedBox(width: 8),
          const Expanded(
            child: Divider(color: BillReportTheme.grd, height: 1, thickness: 1),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class _LabeledBox extends StatelessWidget {
  final String label;
  final Widget child;
  final double bottomSpacing;

  const _LabeledBox({
    required this.label,
    required this.child,
    this.bottomSpacing = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: BillReportTheme.label),
          const SizedBox(height: 5),
          child,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;

  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    final numeric = keyboardType == TextInputType.number;
    return _LabeledBox(
      label: label,
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        minLines: maxLines > 1 ? 2 : 1,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        inputFormatters: numeric
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        style: BillReportTheme.input,
        decoration: BillReportTheme.inputDecoration(hint: hint),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final DateTime? firstDate;
  final ValueChanged<DateTime?> onChanged;
  final double bottomSpacing;

  const _DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.bottomSpacing = 14,
  });

  @override
  Widget build(BuildContext context) {
    final text = value == null
        ? 'dd/mm/yyyy'
        : DateFormat('dd/MM/yyyy').format(value!);
    return _LabeledBox(
      label: label,
      bottomSpacing: bottomSpacing,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          final picked = await _pickDate(
            context,
            initial: value ?? firstDate,
            firstDate: firstDate,
          );
          if (picked != null) onChanged(picked);
        },
        child: InputDecorator(
          decoration: BillReportTheme.inputDecoration(
            suffixIcon: value == null
                ? const Icon(
                    Icons.calendar_today,
                    size: 18,
                    color: BillReportTheme.mid,
                  )
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: BillReportTheme.mute,
                    ),
                    onPressed: () => onChanged(null),
                  ),
          ),
          child: Text(
            text,
            style: BillReportTheme.input.copyWith(
              color: value == null
                  ? BillReportTheme.mute.withValues(alpha: 0.7)
                  : BillReportTheme.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: BillReportTheme.lite,
        border: Border.all(color: BillReportTheme.grd, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: BillReportTheme.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: BillReportTheme.navy,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: BillReportTheme.sans,
                    fontSize: 11.5,
                    color: BillReportTheme.mute,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: BillReportTheme.navy,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: BillReportTheme.grd,
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _TagChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        color: BillReportTheme.navy,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: BillReportTheme.sans,
                fontSize: 12.5,
                color: Colors.white,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Remove $label',
            child: InkWell(
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.fromLTRB(6, 5, 8, 5),
                child: Icon(Icons.close, size: 14, color: Colors.white70),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HintChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HintChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: selected ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? BillReportTheme.navy : Colors.white,
          border: Border.all(
            color: selected ? BillReportTheme.navy : BillReportTheme.grd,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: BillReportTheme.sans,
            fontSize: 12,
            color: selected ? Colors.white : BillReportTheme.mid,
          ),
        ),
      ),
    );
  }
}

class _DateTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _DateTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: active ? BillReportTheme.navy : Colors.white,
          border: Border.all(
            color: active ? BillReportTheme.navy : BillReportTheme.grd,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? Colors.white : BillReportTheme.navy,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: BillReportTheme.sans,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: active ? Colors.white : BillReportTheme.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayToggle extends StatelessWidget {
  final String label;
  final bool excluded;
  final VoidCallback onTap;

  const _DayToggle({
    required this.label,
    required this.excluded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: excluded,
      label: 'Exclude $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: excluded ? const Color(0xFFFDECEA) : Colors.white,
            border: Border.all(
              color: excluded ? const Color(0xFFF5B7B1) : BillReportTheme.grd,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: BillReportTheme.sans,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: excluded ? BillReportTheme.danger : BillReportTheme.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool expand;
  final VoidCallback? onTap;

  const _SmallButton({
    required this.label,
    this.icon,
    this.expand = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: BillReportTheme.navy,
        backgroundColor: Colors.white,
        side: const BorderSide(color: BillReportTheme.grd, width: 1.5),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        textStyle: const TextStyle(
          fontFamily: BillReportTheme.sans,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 6)],
          Text(label),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

class _DangerButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _DangerButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: BillReportTheme.danger,
        backgroundColor: BillReportTheme.dangerBg,
        side: const BorderSide(color: BillReportTheme.dangerBorder, width: 1.5),
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        textStyle: const TextStyle(
          fontFamily: BillReportTheme.sans,
          fontSize: 13,
        ),
      ),
      child: Text(label),
    );
  }
}
