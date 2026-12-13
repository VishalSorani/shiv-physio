import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/user.dart';
import '/data/modules/patients_repository.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/patients/patients_controller.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_patient_tile.dart';
import '/widgets/app_search_field.dart';

/// The Patients tab.
class PatientManagementScreen
    extends BaseScreenView<PatientManagementController> {
  const PatientManagementScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final dashboard = Get.find<DoctorDashboardController>();
    final clearance = AppBottomNavBar.clearance(context);
    return Stack(
      children: [
        Column(
          children: [
            GetBuilder<PatientManagementController>(
              id: PatientManagementController.countId,
              builder: (c) => AppPageHeader(
                title: 'Patients'.tr,
                subtitle: switch (c.total) {
                  null => null,
                  1 => '1 patient'.tr,
                  final total => '@total patients'.trParams({
                    'total': '$total',
                  }),
                },
                showBack: false,
                actions: [
                  AppIconButton(
                    AppIcons.plus,
                    tooltip: 'Add patient'.tr,
                    onTap: dashboard.addPatient,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppSearchField(
                controller: controller.searchController,
                hint: 'Search name or phone'.tr,
                onChanged: controller.onSearchChanged,
              ),
            ),
            const SizedBox(height: 12),
            GetBuilder<PatientManagementController>(
              id: PatientManagementController.filterId,
              builder: (c) => AppChipRow(
                labels: ['All'.tr, 'Active plan'.tr, 'New'.tr],
                selectedIndex: c.filter.index,
                onChanged: c.onFilterChanged,
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _PatientList(
                controller: controller,
                bottomPadding: clearance + 68,
                onTap: dashboard.openPatient,
              ),
            ),
          ],
        ),
        Positioned(
          right: 20,
          bottom: clearance + 4,
          child: AppFab(label: 'Add patient'.tr, onTap: dashboard.addPatient),
        ),
      ],
    );
  }
}

/// Page to choose one patient. Pops with the [User].
class PatientPickerScreen extends StatefulWidget {
  const PatientPickerScreen({super.key});

  static const String _tag = 'patient_picker';

  static Future<User?> open() =>
      Get.to<User>(() => const PatientPickerScreen())!;

  @override
  State<PatientPickerScreen> createState() => _PatientPickerScreenState();
}

/// The page owns its list controller: made when it opens, removed when it
/// closes. (A route binding could be gone by the first build, which left
/// the page blank.)
class _PatientPickerScreenState extends State<PatientPickerScreen> {
  late final PatientManagementController controller = _create();

  static PatientManagementController _create() {
    const tag = PatientPickerScreen._tag;
    // An old picker that was never cleaned up would be reused by Get.put
    if (Get.isRegistered<PatientManagementController>(tag: tag)) {
      Get.delete<PatientManagementController>(tag: tag, force: true);
    }
    return Get.put(
      PatientManagementController(Get.find<PatientsRepository>()),
      tag: tag,
    );
  }

  @override
  void dispose() {
    const tag = PatientPickerScreen._tag;
    if (Get.isRegistered<PatientManagementController>(tag: tag) &&
        identical(
          Get.find<PatientManagementController>(tag: tag),
          controller,
        )) {
      Get.delete<PatientManagementController>(tag: tag, force: true);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Choose patient'.tr),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: AppSearchField(
              controller: controller.searchController,
              hint: 'Search name or phone'.tr,
              onChanged: controller.onSearchChanged,
            ),
          ),
          Expanded(
            child: _PatientList(
              controller: controller,
              tag: PatientPickerScreen._tag,
              bottomPadding: 24,
              onTap: (patient) => Get.back(result: patient),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientList extends StatelessWidget {
  final PatientManagementController controller;
  final String? tag;
  final double bottomPadding;
  final ValueChanged<User> onTap;

  const _PatientList({
    required this.controller,
    this.tag,
    required this.bottomPadding,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refreshPatients,
      child: GetBuilder<PatientManagementController>(
        id: PatientManagementController.listId,
        tag: tag,
        builder: (c) => ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 0, 20, bottomPadding),
          itemCount: c.patients.length + 1,
          itemBuilder: (context, index) {
            if (index == c.patients.length) return _footer(c);
            final item = c.patients[index];
            return AppPatientTile(
              item: item,
              isFirst: index == 0,
              isLast: index == c.patients.length - 1,
              onTap: () => onTap(item.patient),
            );
          },
        ),
      ),
    );
  }

  Widget _footer(PatientManagementController c) {
    if (c.failed) {
      return AppEmptyState(
        title: 'Could not load patients'.tr,
        message: 'Check your internet connection and try again.'.tr,
        actionLabel: 'Try again'.tr,
        onAction: c.retry,
      );
    }
    if (c.patients.isEmpty && !c.isLoading) {
      final searching = c.searchController.text.trim().isNotEmpty;
      return AppEmptyState(
        icon: AppIcons.people,
        title: searching ? 'No patient found'.tr : 'No patients here yet'.tr,
        message: searching
            ? 'Check the spelling or search by phone number.'.tr
            : 'Patients you add, or who sign up in the app, are listed here.'
                  .tr,
      );
    }
    if (!c.hasMore) return const SizedBox.shrink();
    // The end of the list is on screen: fetch the next page after this frame
    WidgetsBinding.instance.addPostFrameCallback((_) => c.loadMore());
    return const AppLoading(padding: 20);
  }
}
