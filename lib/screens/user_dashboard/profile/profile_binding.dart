import 'package:get/get.dart';

import '/data/modules/auth_repository.dart';
import '/data/service/remote_config_service.dart';
import '/data/service/storage_service.dart';
import '/screens/user_dashboard/profile/profile_controller.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<ProfileController>(
      ProfileController(
        Get.find<StorageService>(),
        Get.find<AuthRepository>(),
        RemoteConfigService.instance,
      ),
    );
  }
}
