import 'package:get/get.dart';

import '/data/modules/auth_repository.dart';
import '/data/service/remote_config_service.dart';
import '/data/service/storage_service.dart';
import '/screens/doctor_dashboard/more/more_controller.dart';

class DoctorMoreBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DoctorMoreController>(
      () => DoctorMoreController(
        Get.find<StorageService>(),
        Get.find<AuthRepository>(),
        Get.find<RemoteConfigService>(),
      ),
      fenix: true,
    );
  }
}
