import 'package:get/get.dart';

import '../../../data/models/treatment_plan.dart';
import '../../../data/modules/patients_repository.dart';
import 'treatment_plan_form_controller.dart';

class TreatmentPlanFormBinding extends Bindings {
  final String patientId;
  final TreatmentPlan? existingPlan;

  TreatmentPlanFormBinding({required this.patientId, this.existingPlan});

  @override
  void dependencies() {
    Get.lazyPut<TreatmentPlanFormController>(
      () => TreatmentPlanFormController(
        Get.find<PatientsRepository>(),
        patientId: patientId,
        existingPlan: existingPlan,
      ),
    );
  }
}
