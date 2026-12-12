import 'package:get/get.dart';

import '/data/modules/profile_repository.dart';
import '/screens/doctor_dashboard/profile/profile_controller.dart';

class DoctorProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<DoctorProfileController>(
      DoctorProfileController(Get.find<ProfileRepository>()),
    );
  }
}
