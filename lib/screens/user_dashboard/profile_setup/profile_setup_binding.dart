import 'package:get/get.dart';

import '/data/modules/profile_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/user_dashboard/profile_setup/profile_setup_controller.dart';

class ProfileSetupBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProfileSetupController>(
      () => ProfileSetupController(
        Get.find<StorageService>(),
        Get.find<ProfileRepository>(),
      ),
    );
  }
}
