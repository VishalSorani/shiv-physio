import 'package:get/get.dart';

import '/data/modules/exercise_repository.dart';
import '/screens/user_dashboard/exercises/exercises_controller.dart';

class ExercisesBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<ExercisesController>(
      ExercisesController(Get.find<ExerciseRepository>()),
    );
  }
}
